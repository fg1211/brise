use crate::model::{Alert, City, Day, Hour, RadarData, RadarFrame, Settings, WeatherData};
use base64::Engine;
use chrono::{Duration, Utc};
use flate2::read::ZlibDecoder;
use serde_json::Value;
use std::fs;
use std::io::Read;
use std::path::PathBuf;
use std::sync::OnceLock;
use std::time::Duration as StdDuration;

const BRIGHT_SKY: &str = "https://api.brightsky.dev";
const OPEN_METEO: &str = "https://api.open-meteo.com/v1/forecast";
const GEOCODING: &str = "https://geocoding-api.open-meteo.com/v1/search";

static HTTP: OnceLock<reqwest::blocking::Client> = OnceLock::new();

fn http() -> &'static reqwest::blocking::Client {
    HTTP.get_or_init(|| {
        reqwest::blocking::Client::builder()
            .user_agent("Brise/2.0 (native GTK weather client)")
            .timeout(StdDuration::from_secs(28))
            .connect_timeout(StdDuration::from_secs(8))
            .build()
            .unwrap_or_else(|_| reqwest::blocking::Client::new())
    })
}

fn cache_path(name: &str) -> PathBuf {
    let dir = crate::model::config_dir().join("cache");
    let _ = fs::create_dir_all(&dir);
    dir.join(format!("{name}.json"))
}

fn cache_key(value: &str) -> String {
    let mut hash: u64 = 0xcbf2_9ce4_8422_2325;
    for byte in value.trim().to_lowercase().bytes() {
        hash ^= byte as u64;
        hash = hash.wrapping_mul(0x0000_0100_0000_01b3);
    }
    format!("{hash:016x}")
}

fn read_json<T: serde::de::DeserializeOwned>(path: &PathBuf) -> Option<T> {
    let raw = fs::read_to_string(path).ok()?;
    serde_json::from_str(&raw).ok()
}

fn write_json<T: serde::Serialize>(path: &PathBuf, value: &T) {
    if let Ok(raw) = serde_json::to_vec(value) {
        let tmp = path.with_extension("json.tmp");
        if fs::write(&tmp, raw).is_ok() {
            let _ = fs::rename(&tmp, path);
        }
    }
}

fn get_json(url: &str, query: &[(&str, String)]) -> Result<Value, String> {
    let response = http().get(url).query(query).send().map_err(|e| format!("Netzwerkfehler: {e}"))?;
    let status = response.status();
    let body = response.text().map_err(|e| format!("Antwort nicht lesbar: {e}"))?;
    if !status.is_success() {
        return Err(format!("Schnittstelle antwortet mit {status}"));
    }
    serde_json::from_str(&body).map_err(|e| format!("Ungültige API-Antwort: {e}"))
}

fn num(value: Option<&Value>) -> Option<f64> {
    value.and_then(Value::as_f64).filter(|v| v.is_finite())
}

fn strval(value: Option<&Value>) -> String {
    value.and_then(Value::as_str).unwrap_or("").to_string()
}

fn text_array(value: Option<&Value>) -> Vec<String> {
    value.and_then(Value::as_array)
        .map(|a| a.iter().map(|v| strval(Some(v))).collect())
        .unwrap_or_default()
}

fn open_meteo_condition(code: i64, is_day: bool) -> (String, String) {
    let icon = match code {
        0 => if is_day { "clear-day" } else { "clear-night" },
        1 | 2 => if is_day { "partly-cloudy-day" } else { "partly-cloudy-night" },
        3 => "cloudy",
        45 | 48 => "fog",
        51 | 53 | 55 | 61 | 63 | 65 | 80 | 81 | 82 => "rain",
        56 | 57 | 66 | 67 => "sleet",
        71 | 73 | 75 | 77 | 85 | 86 => "snow",
        95 | 96 | 99 => "thunderstorm",
        _ => "cloudy",
    };
    let condition = match code {
        0 => "clear", 1 | 2 => "partly-cloudy", 3 => "cloudy", 45 | 48 => "fog",
        51 | 53 | 55 | 61 | 63 | 65 | 80 | 81 | 82 => "rain",
        56 | 57 | 66 | 67 => "sleet", 71 | 73 | 75 | 77 | 85 | 86 => "snow",
        95 | 96 | 99 => "thunderstorm", _ => "cloudy",
    };
    (icon.into(), condition.into())
}

fn apparent_temperature(temperature: f64, wind: Option<f64>, humidity: Option<f64>) -> f64 {
    let wind = wind.unwrap_or(0.0);
    if temperature <= 10.0 && wind > 4.8 {
        let v = wind.powf(0.16);
        return 13.12 + 0.6215 * temperature - 11.37 * v + 0.3965 * temperature * v;
    }
    if temperature >= 27.0 {
        let h = humidity.unwrap_or(50.0);
        return temperature + 0.33 * h - 4.0;
    }
    temperature
}

fn parse_bright_sky(current: &Value, hourly: &Value, city: &City) -> WeatherData {
    let now = current.get("weather").cloned().unwrap_or(Value::Null);
    let records = hourly.get("weather").and_then(Value::as_array).cloned().unwrap_or_default();
    let mut hours = Vec::new();
    let mut days: Vec<Day> = Vec::new();
    for record in &records {
        let timestamp = strval(record.get("timestamp"));
        if timestamp.is_empty() { continue; }
        let temperature = num(record.get("temperature")).unwrap_or(0.0);
        let icon = strval(record.get("icon"));
        let condition = strval(record.get("condition"));
        hours.push(Hour {
            timestamp: timestamp.clone(), temperature, icon: icon.clone(), condition: condition.clone(),
            precipitation: num(record.get("precipitation")).unwrap_or(0.0),
            probability: num(record.get("precipitation_probability")),
        });
        let date = timestamp.chars().take(10).collect::<String>();
        if let Some(day) = days.iter_mut().find(|d| d.date == date) {
            day.high = day.high.max(temperature);
            day.low = day.low.min(temperature);
            day.precipitation += num(record.get("precipitation")).unwrap_or(0.0);
        } else {
            days.push(Day {
                date, high: temperature, low: temperature, icon, condition,
                precipitation: num(record.get("precipitation")).unwrap_or(0.0),
                sunrise: String::new(), sunset: String::new(),
            });
        }
    }
    days.truncate(8);
    WeatherData {
        city_id: city.id.clone(),
        provider: "dwd".into(),
        station: current.get("sources").and_then(Value::as_array)
            .and_then(|a| a.first()).and_then(|s| s.get("station_name"))
            .and_then(Value::as_str).unwrap_or("DWD-Station").into(),
        observed_at: strval(now.get("timestamp")),
        temperature: num(now.get("temperature")).unwrap_or(0.0),
        feels_like: Some(apparent_temperature(
            num(now.get("temperature")).unwrap_or(0.0),
            num(now.get("wind_speed_10")),
            num(now.get("relative_humidity")),
        )),
        humidity: num(now.get("relative_humidity")),
        wind_speed: num(now.get("wind_speed_10")),
        wind_gust: num(now.get("wind_gust_speed_10")),
        wind_dir: num(now.get("wind_direction_10")),
        pressure: num(now.get("pressure_msl")),
        visibility: num(now.get("visibility")),
        precipitation: num(now.get("precipitation_60")),
        dew_point: num(now.get("dew_point")),
        cloud_cover: num(now.get("cloud_cover")),
        sunshine_minutes: num(now.get("sunshine_60")),
        night: strval(now.get("icon")).contains("night"),
        icon: strval(now.get("icon")),
        condition: strval(now.get("condition")),
        hours, days,
        alerts: Vec::new(),
        fetched_at: Utc::now().timestamp(),
        stale: false,
    }
}

fn parse_open_meteo(response: &Value, city: &City) -> WeatherData {
    let current = response.get("current").cloned().unwrap_or(Value::Null);
    let hourly_raw = response.get("hourly").cloned().unwrap_or(Value::Null);
    let daily_raw = response.get("daily").cloned().unwrap_or(Value::Null);
    let code = current.get("weather_code").and_then(Value::as_i64).unwrap_or(3);
    let is_day = current.get("is_day").and_then(Value::as_i64).unwrap_or(1) != 0;
    let (icon, condition) = open_meteo_condition(code, is_day);

    let times = text_array(hourly_raw.get("time"));
    let mut hours = Vec::new();
    for (index, timestamp) in times.iter().enumerate() {
        let at = |key: &str| hourly_raw.get(key).and_then(Value::as_array).and_then(|a| a.get(index));
        let temperature = match num(at("temperature_2m")) { Some(v) => v, None => continue };
        let hour_code = at("weather_code").and_then(Value::as_i64).unwrap_or(3);
        let hour_day = at("is_day").and_then(Value::as_i64).unwrap_or(1) != 0;
        let (hour_icon, hour_condition) = open_meteo_condition(hour_code, hour_day);
        hours.push(Hour {
            timestamp: timestamp.clone(), temperature, icon: hour_icon, condition: hour_condition,
            precipitation: num(at("precipitation")).unwrap_or(0.0),
            probability: num(at("precipitation_probability")),
        });
    }

    let dates = text_array(daily_raw.get("time"));
    let mut days = Vec::new();
    for (index, date) in dates.iter().enumerate() {
        let at = |key: &str| daily_raw.get(key).and_then(Value::as_array).and_then(|a| a.get(index));
        let high = match num(at("temperature_2m_max")) { Some(v) => v, None => continue };
        let low = num(at("temperature_2m_min")).unwrap_or(high);
        let day_code = at("weather_code").and_then(Value::as_i64).unwrap_or(3);
        let (day_icon, day_condition) = open_meteo_condition(day_code, true);
        days.push(Day {
            date: date.clone(), high, low, icon: day_icon, condition: day_condition,
            precipitation: num(at("precipitation_sum")).unwrap_or(0.0),
            sunrise: strval(at("sunrise")), sunset: strval(at("sunset")),
        });
    }

    WeatherData {
        city_id: city.id.clone(),
        provider: "open-meteo".into(),
        station: "Open-Meteo".into(),
        observed_at: strval(current.get("time")),
        temperature: num(current.get("temperature_2m")).unwrap_or(0.0),
        feels_like: num(current.get("apparent_temperature")),
        humidity: num(current.get("relative_humidity_2m")),
        wind_speed: num(current.get("wind_speed_10m")),
        wind_gust: num(current.get("wind_gusts_10m")),
        wind_dir: num(current.get("wind_direction_10m")),
        pressure: num(current.get("pressure_msl")),
        visibility: num(current.get("visibility")),
        precipitation: num(current.get("precipitation")),
        dew_point: num(current.get("dew_point_2m")),
        cloud_cover: num(current.get("cloud_cover")),
        sunshine_minutes: num(current.get("sunshine_duration")).map(|v| v / 60.0),
        night: !is_day,
        icon, condition,
        hours, days,
        alerts: Vec::new(),
        fetched_at: Utc::now().timestamp(),
        stale: false,
    }
}

pub fn fetch_weather(city: &City, settings: &Settings, force: bool) -> Result<WeatherData, String> {
    let key = format!("weather_{}_{}", cache_key(&city.id), if settings.uses_dwd(city) { "dwd" } else { "om" });
    let path = cache_path(&key);
    let cached: Option<WeatherData> = read_json(&path);
    if !force {
        if let Some(data) = &cached {
            let age = Utc::now().timestamp() - data.fetched_at;
            if (0..600).contains(&age) { return Ok(data.clone()); }
        }
    }

    let result = if settings.uses_dwd(city) {
        let now = Utc::now();
        let from = (now - Duration::hours(30)).to_rfc3339_opts(chrono::SecondsFormat::Secs, true);
        let to = (now + Duration::days(8)).to_rfc3339_opts(chrono::SecondsFormat::Secs, true);
        let current = get_json(&format!("{BRIGHT_SKY}/current_weather"), &[
            ("lat", city.lat.to_string()), ("lon", city.lon.to_string()),
            ("tz", "Europe/Berlin".into()), ("units", "dwd".into()), ("max_dist", "50000".into()),
        ]);
        let hourly = get_json(&format!("{BRIGHT_SKY}/weather"), &[
            ("date", from), ("last_date", to), ("lat", city.lat.to_string()),
            ("lon", city.lon.to_string()), ("tz", "Europe/Berlin".into()), ("units", "dwd".into()),
        ]);
        match (current, hourly) {
            (Ok(c), Ok(h)) => Ok(parse_bright_sky(&c, &h, city)),
            (Err(e), _) | (_, Err(e)) => Err(e),
        }
    } else {
        let current_fields = "temperature_2m,relative_humidity_2m,apparent_temperature,dew_point_2m,precipitation,weather_code,cloud_cover,pressure_msl,visibility,wind_speed_10m,wind_direction_10m,wind_gusts_10m,is_day";
        let hourly_fields = "temperature_2m,precipitation,precipitation_probability,weather_code,is_day";
        let daily_fields = "temperature_2m_max,temperature_2m_min,weather_code,precipitation_sum,sunrise,sunset,sunshine_duration";
        get_json(OPEN_METEO, &[
            ("latitude", city.lat.to_string()), ("longitude", city.lon.to_string()),
            ("current", current_fields.into()), ("hourly", hourly_fields.into()), ("daily", daily_fields.into()),
            ("timezone", "auto".into()), ("forecast_days", "8".into()), ("past_days", "2".into()),
            ("wind_speed_unit", "kmh".into()), ("precipitation_unit", "mm".into()),
        ]).map(|value| parse_open_meteo(&value, city))
    };

    match result {
        Ok(mut data) => {
            data.alerts = alerts_for(city);
            write_json(&path, &data);
            Ok(data)
        }
        Err(error) => cached.map(|mut data| { data.stale = true; data }).ok_or(error),
    }
}

pub fn search_places(query: &str, language: &str) -> Result<Vec<City>, String> {
    if query.trim().len() < 2 { return Ok(Vec::new()); }
    let value = get_json(GEOCODING, &[
        ("name", query.trim().to_string()), ("count", "12".into()), ("language", language.to_string()),
    ])?;
    let mut cities = Vec::new();
    for result in value.get("results").and_then(Value::as_array).cloned().unwrap_or_default() {
        let lat = match num(result.get("latitude")) { Some(v) => v, None => continue };
        let lon = match num(result.get("longitude")) { Some(v) => v, None => continue };
        let name = strval(result.get("name"));
        if name.is_empty() { continue; }
        let country = {
            let code = strval(result.get("country_code"));
            if code.is_empty() { "DE".into() } else { code.to_uppercase() }
        };
        let id = match result.get("id").and_then(Value::as_u64) {
            Some(id) => format!("ort-{id}"),
            None => format!("ort-{}", cache_key(&format!("{name}-{lat}-{lon}"))),
        };
        cities.push(City {
            id, name,
            state: {
                let admin = strval(result.get("admin1"));
                if admin.is_empty() { strval(result.get("country")) } else { admin }
            },
            country, lat, lon, custom: true,
        });
    }
    Ok(cities)
}

fn decode_radar_frame(encoded: &str, width: usize, height: usize, step: usize) -> Option<(usize, usize, String)> {
    let compressed = base64::engine::general_purpose::STANDARD.decode(encoded.as_bytes()).ok()?;
    let expected = width * height * 2;
    let mut decoder = ZlibDecoder::new(compressed.as_slice()).take(expected as u64 + 1);
    let mut raw = Vec::with_capacity(expected);
    decoder.read_to_end(&mut raw).ok()?;
    if raw.len() != expected { return None; }
    let out_width = (width + step - 1) / step;
    let out_height = (height + step - 1) / step;
    let mut sums = vec![0u64; out_width * out_height];
    let mut counts = vec![0u32; out_width * out_height];
    for y in 0..height {
        for x in 0..width {
            let index = (y * width + x) * 2;
            let value = u16::from_le_bytes([raw[index], raw[index + 1]]) as u64;
            if value == 0 { continue; }
            let slot = (y / step) * out_width + (x / step);
            sums[slot] += value;
            counts[slot] += 1;
        }
    }
    let out: Vec<u8> = sums.iter().zip(counts.iter()).map(|(sum, count)| {
        if *count > 0 { (*sum / *count as u64).min(255) as u8 } else { 0 }
    }).collect();
    Some((out_width, out_height, base64::engine::general_purpose::STANDARD.encode(out)))
}

pub fn fetch_radar(city: &City, force: bool) -> Result<RadarData, String> {
    let key = format!("radar_{}_{}", cache_key(&format!("{:.4}", city.lat)), cache_key(&format!("{:.4}", city.lon)));
    let path = cache_path(&key);
    let cached: Option<RadarData> = read_json(&path);
    if !force {
        if let Some(data) = &cached {
            let age = Utc::now().timestamp() - data.fetched_at;
            if (0..240).contains(&age) { return Ok(data.clone()); }
        }
    }
    let now = Utc::now();
    let from = (now - Duration::minutes(65)).to_rfc3339_opts(chrono::SecondsFormat::Secs, true);
    let to = (now + Duration::minutes(95)).to_rfc3339_opts(chrono::SecondsFormat::Secs, true);
    let payload = get_json(&format!("{BRIGHT_SKY}/radar"), &[
        ("lat", city.lat.to_string()), ("lon", city.lon.to_string()),
        ("distance", "120000".into()), ("date", from), ("last_date", to),
        ("format", "compressed".into()), ("tz", "Europe/Berlin".into()),
    ]);
    let payload = match payload {
        Ok(p) => p,
        Err(e) => return cached.ok_or(e),
    };
    let bbox = payload.get("bbox").and_then(Value::as_array).ok_or("Radar-Antwort ohne Box.")?;
    if bbox.len() != 4 { return Err("Ungültige Radar-Box.".into()); }
    let top = bbox[0].as_u64().unwrap_or(0) as usize;
    let left = bbox[1].as_u64().unwrap_or(0) as usize;
    let bottom = bbox[2].as_u64().unwrap_or(0) as usize;
    let right = bbox[3].as_u64().unwrap_or(0) as usize;
    let full_width = right.saturating_sub(left) + 1;
    let full_height = bottom.saturating_sub(top) + 1;
    if full_width == 0 || full_height == 0 || full_width > 900 || full_height > 900 {
        return Err("Ungültige Radar-Auflösung.".into());
    }
    let step = ((full_width.max(full_height) as f64 / 180.0).ceil() as usize).max(1);
    let records = payload.get("radar").and_then(Value::as_array).cloned().unwrap_or_default();
    let mut frames = Vec::new();
    for record in records.iter().rev().take(31).rev() {
        let timestamp = strval(record.get("timestamp"));
        let encoded = strval(record.get("precipitation_5"));
        if encoded.is_empty() { continue; }
        if let Some((w, h, data)) = decode_radar_frame(&encoded, full_width, full_height, step) {
            frames.push(RadarFrame { timestamp, width: w, height: h, data });
        }
    }
    if frames.is_empty() { return cached.ok_or_else(|| "Keine Radardaten verfügbar.".to_string()); }
    let data = RadarData { frames, distance: 120_000, fetched_at: Utc::now().timestamp() };
    write_json(&path, &data);
    Ok(data)
}

pub fn alerts_for(city: &City) -> Vec<Alert> {
    if !city.country.eq_ignore_ascii_case("DE") { return Vec::new(); }
    let now = Utc::now().to_rfc3339_opts(chrono::SecondsFormat::Secs, true);
    let value = match get_json(&format!("{BRIGHT_SKY}/alerts"), &[
        ("lat", city.lat.to_string()), ("lon", city.lon.to_string()),
        ("tz", "Europe/Berlin".into()), ("date", now),
    ]) { Ok(v) => v, Err(_) => return Vec::new() };
    let now_ts = Utc::now().timestamp();
    value.get("alerts").and_then(Value::as_array).cloned().unwrap_or_default()
        .into_iter().filter(|a| {
            let expires = strval(a.get("expires"));
            chrono::DateTime::parse_from_rfc3339(&expires).map(|t| t.timestamp() > now_ts).unwrap_or(false)
        })
        .map(|a| Alert {
            event: strval(a.get("event")), headline: strval(a.get("headline")),
            severity: strval(a.get("severity")),
        }).collect()
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::model::{builtin_cities, Settings};

    #[test]
    fn dwd_weather_has_forecast() {
        let city = builtin_cities().into_iter().find(|c| c.id == "berlin").unwrap();
        let data = fetch_weather(&city, &Settings::default(), true).expect("weather request");
        assert_eq!(data.provider, "dwd");
        assert!(!data.hours.is_empty());
        assert!(!data.days.is_empty());
    }

    #[test]
    fn worldwide_search_finds_foreign_place() {
        let places = search_places("Paris", "en").expect("search request");
        assert!(places.iter().any(|c| c.country == "FR"));
    }
}
