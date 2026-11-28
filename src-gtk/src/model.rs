use serde::{Deserialize, Serialize};
use std::fs;
use std::path::PathBuf;

#[derive(Clone, Debug, Serialize, Deserialize, PartialEq)]
pub struct City {
    pub id: String,
    pub name: String,
    pub state: String,
    #[serde(default = "default_country")]
    pub country: String,
    pub lat: f64,
    pub lon: f64,
    #[serde(default)]
    pub custom: bool,
}

fn default_country() -> String { "DE".into() }

fn city(id: &str, name: &str, state: &str, lat: f64, lon: f64) -> City {
    City { id: id.into(), name: name.into(), state: state.into(), country: "DE".into(), lat, lon, custom: false }
}

pub fn builtin_cities() -> Vec<City> {
    vec![
    city("berlin", "Berlin", "Berlin", 52.52, 13.405),
    city("hamburg", "Hamburg", "Hamburg", 53.5511, 9.9937),
    city("muenchen", "München", "Bayern", 48.1351, 11.582),
    city("koeln", "Köln", "Nordrhein-Westfalen", 50.9375, 6.9603),
    city("frankfurt", "Frankfurt", "Hessen", 50.1109, 8.6821),
    city("stuttgart", "Stuttgart", "Baden-Württemberg", 48.7758, 9.1829),
    city("duesseldorf", "Düsseldorf", "Nordrhein-Westfalen", 51.2277, 6.7735),
    city("leipzig", "Leipzig", "Sachsen", 51.3397, 12.3731),
    city("dortmund", "Dortmund", "Nordrhein-Westfalen", 51.5136, 7.4653),
    city("bremen", "Bremen", "Bremen", 53.0793, 8.8017),
    city("dresden", "Dresden", "Sachsen", 51.0504, 13.7373),
    city("hannover", "Hannover", "Niedersachsen", 52.3759, 9.732),
    city("nuernberg", "Nürnberg", "Bayern", 49.4521, 11.0767),
    city("rostock", "Rostock", "Mecklenburg-Vorpommern", 54.0924, 12.0991),
    city("kiel", "Kiel", "Schleswig-Holstein", 54.3233, 10.1228),
    city("magdeburg", "Magdeburg", "Sachsen-Anhalt", 52.1205, 11.6276),
    city("erfurt", "Erfurt", "Thüringen", 50.9848, 11.0299),
    city("saarbruecken", "Saarbrücken", "Saarland", 49.2402, 6.9969),
    city("freiburg", "Freiburg", "Baden-Württemberg", 47.999, 7.8421),
    city("mainz", "Mainz", "Rheinland-Pfalz", 49.9929, 8.2473),
    city("muenster", "Münster", "Nordrhein-Westfalen", 51.9607, 7.6261),
    city("essen", "Essen", "Nordrhein-Westfalen", 51.4556, 7.0116),
    city("duisburg", "Duisburg", "Nordrhein-Westfalen", 51.4344, 6.7623),
    city("bochum", "Bochum", "Nordrhein-Westfalen", 51.4818, 7.2162),
    city("wuppertal", "Wuppertal", "Nordrhein-Westfalen", 51.2562, 7.1508),
    city("bielefeld", "Bielefeld", "Nordrhein-Westfalen", 52.0302, 8.5325),
    city("bonn", "Bonn", "Nordrhein-Westfalen", 50.7374, 7.0982),
    city("mannheim", "Mannheim", "Baden-Württemberg", 49.4875, 8.466),
    city("karlsruhe", "Karlsruhe", "Baden-Württemberg", 49.0069, 8.4037),
    city("augsburg", "Augsburg", "Bayern", 48.3705, 10.8978),
    city("wiesbaden", "Wiesbaden", "Hessen", 50.0782, 8.2398),
    city("moenchengladbach", "Mönchengladbach", "Nordrhein-Westfalen", 51.1805, 6.4428),
    city("gelsenkirchen", "Gelsenkirchen", "Nordrhein-Westfalen", 51.5177, 7.0857),
    city("aachen", "Aachen", "Nordrhein-Westfalen", 50.7753, 6.0839),
    city("braunschweig", "Braunschweig", "Niedersachsen", 52.2689, 10.5268),
    city("chemnitz", "Chemnitz", "Sachsen", 50.8278, 12.9214),
    city("halle", "Halle (Saale)", "Sachsen-Anhalt", 51.4969, 11.9688),
    city("krefeld", "Krefeld", "Nordrhein-Westfalen", 51.3388, 6.5853),
    city("luebeck", "Lübeck", "Schleswig-Holstein", 53.8655, 10.6866),
    city("oberhausen", "Oberhausen", "Nordrhein-Westfalen", 51.4963, 6.8516),
    city("kassel", "Kassel", "Hessen", 51.3127, 9.4797),
    city("hagen", "Hagen", "Nordrhein-Westfalen", 51.3671, 7.4633),
    city("potsdam", "Potsdam", "Brandenburg", 52.3906, 13.0645),
    city("hamm", "Hamm", "Nordrhein-Westfalen", 51.6739, 7.815),
    city("ludwigshafen", "Ludwigshafen", "Rheinland-Pfalz", 49.4774, 8.4452),
    city("oldenburg", "Oldenburg", "Niedersachsen", 53.1435, 8.2146),
    city("osnabrueck", "Osnabrück", "Niedersachsen", 52.2799, 8.0472),
    city("leverkusen", "Leverkusen", "Nordrhein-Westfalen", 51.0459, 7.0192),
    city("heidelberg", "Heidelberg", "Baden-Württemberg", 49.3988, 8.6724),
    city("darmstadt", "Darmstadt", "Hessen", 49.8728, 8.6512),
    city("regensburg", "Regensburg", "Bayern", 49.0134, 12.1016),
    city("wuerzburg", "Würzburg", "Bayern", 49.7913, 9.9534),
    city("ulm", "Ulm", "Baden-Württemberg", 48.4011, 9.9876),
    city("heilbronn", "Heilbronn", "Baden-Württemberg", 49.1427, 9.2109),
    city("pforzheim", "Pforzheim", "Baden-Württemberg", 48.8922, 8.6946),
    city("wolfsburg", "Wolfsburg", "Niedersachsen", 52.4227, 10.7865),
    city("goettingen", "Göttingen", "Niedersachsen", 51.5413, 9.9158),
    city("reutlingen", "Reutlingen", "Baden-Württemberg", 48.4919, 9.2043),
    city("koblenz", "Koblenz", "Rheinland-Pfalz", 50.3569, 7.589),
    city("flensburg", "Flensburg", "Schleswig-Holstein", 54.7937, 9.4469),
    city("trier", "Trier", "Rheinland-Pfalz", 49.75, 6.6333),
    city("jena", "Jena", "Thüringen", 50.9271, 11.5892),
    city("cottbus", "Cottbus", "Brandenburg", 51.7563, 14.3329),
    city("schwerin", "Schwerin", "Mecklenburg-Vorpommern", 53.6355, 11.4012),
    city("goerlitz", "Görlitz", "Sachsen", 51.1526, 14.9885),
    city("konstanz", "Konstanz", "Baden-Württemberg", 47.6779, 9.1732),
    city("garmisch", "Garmisch-Partenkirchen", "Bayern", 47.4917, 11.0955),
    city("westerland", "Sylt (Westerland)", "Schleswig-Holstein", 54.9079, 8.3033),
    city("berchtesgaden", "Berchtesgaden", "Bayern", 47.6325, 13.001),
    city("norderney", "Norderney", "Niedersachsen", 53.7086, 7.1544),
    city("zugspitze", "Zugspitze", "Bayern", 47.4211, 10.9853),
    ]
}

pub fn config_dir() -> PathBuf {
    let base = std::env::var_os("XDG_CONFIG_HOME")
        .map(PathBuf::from)
        .or_else(|| std::env::var_os("HOME").map(|h| PathBuf::from(h).join(".config")))
        .unwrap_or_else(|| PathBuf::from("."));
    let dir = base.join("brise").join("v2");
    let _ = fs::create_dir_all(&dir);
    dir
}

fn file(name: &str) -> PathBuf { config_dir().join(name) }

fn load_json<T: Default + for<'de> Deserialize<'de>>(name: &str) -> T {
    fs::read_to_string(file(name))
        .ok()
        .and_then(|raw| serde_json::from_str(&raw).ok())
        .unwrap_or_default()
}

fn save_json<T: Serialize>(name: &str, value: &T) {
    if let Ok(raw) = serde_json::to_string_pretty(value) {
        let path = file(name);
        let tmp = path.with_extension("json.tmp");
        if fs::write(&tmp, raw).is_ok() {
            let _ = fs::rename(&tmp, path);
        }
    }
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(default)]
pub struct Settings {
    pub theme: String,
    pub language: String,
    pub country: String,
    pub provider: String,
    pub temp_unit: String,
    pub wind_unit: String,
    pub refresh_minutes: u32,
    pub animations: bool,
}

impl Default for Settings {
    fn default() -> Self {
        Self {
            theme: "system".into(),
            language: "de".into(),
            country: "DE".into(),
            provider: "dwd".into(),
            temp_unit: "c".into(),
            wind_unit: "kmh".into(),
            refresh_minutes: 10,
            animations: true,
        }
    }
}

impl Settings {
    pub fn load() -> Self {
        let mut value: Self = load_json("settings.json");
        if !["system", "light", "dark"].contains(&value.theme.as_str()) { value.theme = "system".into(); }
        if !["de", "en", "nl"].contains(&value.language.as_str()) { value.language = "de".into(); }
        value.country = value.country.trim().to_uppercase();
        if value.country != "DE" && value.country != "ALL" { value.country = "DE".into(); }
        if !["dwd", "open-meteo"].contains(&value.provider.as_str()) { value.provider = "dwd".into(); }
        if value.country == "ALL" || value.provider == "open-meteo" { value.provider = "open-meteo".into(); }
        value
    }

    pub fn save(&self) { save_json("settings.json", self); }

    pub fn uses_dwd(&self, city: &City) -> bool {
        self.country != "ALL"
            && self.provider.eq_ignore_ascii_case("dwd")
            && city.country.eq_ignore_ascii_case("DE")
    }
}

pub fn load_favorites() -> Vec<String> { load_json("favorites.json") }
pub fn save_favorites(ids: &[String]) { save_json("favorites.json", &ids.to_vec()) }

pub fn load_custom_cities() -> Vec<City> {
    let stored: Vec<City> = load_json("cities.json");
    stored.into_iter()
        .filter(|c| c.id.starts_with("ort-") && !c.name.trim().is_empty()
            && c.lat.is_finite() && c.lon.is_finite()
            && (-90.0..=90.0).contains(&c.lat) && (-180.0..=180.0).contains(&c.lon)
            && c.country.len() == 2)
        .map(|mut c| { c.country = c.country.to_uppercase(); c.custom = true; c })
        .collect()
}

pub fn save_custom_cities(cities: &[City]) { save_json("cities.json", &cities.to_vec()) }

pub fn load_selected_city() -> String { load_json("city.json") }
pub fn save_selected_city(id: &str) { save_json("city.json", &id.to_string()) }

#[derive(Clone, Debug, Serialize, Deserialize, Default)]
pub struct Hour {
    #[serde(default)] pub timestamp: String,
    #[serde(default)] pub temperature: f64,
    #[serde(default)] pub icon: String,
    #[serde(default)] pub condition: String,
    #[serde(default)] pub precipitation: f64,
    #[serde(default)] pub probability: Option<f64>,
}

#[derive(Clone, Debug, Serialize, Deserialize, Default)]
pub struct Day {
    #[serde(default)] pub date: String,
    #[serde(default)] pub high: f64,
    #[serde(default)] pub low: f64,
    #[serde(default)] pub icon: String,
    #[serde(default)] pub condition: String,
    #[serde(default)] pub precipitation: f64,
    #[serde(default)] pub sunrise: String,
    #[serde(default)] pub sunset: String,
}

#[derive(Clone, Debug, Serialize, Deserialize, Default)]
pub struct Alert {
    #[serde(default)] pub event: String,
    #[serde(default)] pub headline: String,
    #[serde(default)] pub severity: String,
}

#[derive(Clone, Debug, Serialize, Deserialize, Default)]
pub struct WeatherData {
    #[serde(default)] pub city_id: String,
    #[serde(default)] pub provider: String,
    #[serde(default)] pub station: String,
    #[serde(default)] pub observed_at: String,
    #[serde(default)] pub temperature: f64,
    #[serde(default)] pub feels_like: Option<f64>,
    #[serde(default)] pub humidity: Option<f64>,
    #[serde(default)] pub wind_speed: Option<f64>,
    #[serde(default)] pub wind_gust: Option<f64>,
    #[serde(default)] pub wind_dir: Option<f64>,
    #[serde(default)] pub pressure: Option<f64>,
    #[serde(default)] pub visibility: Option<f64>,
    #[serde(default)] pub precipitation: Option<f64>,
    #[serde(default)] pub dew_point: Option<f64>,
    #[serde(default)] pub cloud_cover: Option<f64>,
    #[serde(default)] pub sunshine_minutes: Option<f64>,
    #[serde(default)] pub night: bool,
    #[serde(default)] pub icon: String,
    #[serde(default)] pub condition: String,
    #[serde(default)] pub hours: Vec<Hour>,
    #[serde(default)] pub days: Vec<Day>,
    #[serde(default)] pub alerts: Vec<Alert>,
    #[serde(default)] pub fetched_at: i64,
    #[serde(default)] pub stale: bool,
}

#[derive(Clone, Debug, Serialize, Deserialize, Default)]
pub struct RadarFrame {
    #[serde(default)] pub timestamp: String,
    #[serde(default)] pub width: usize,
    #[serde(default)] pub height: usize,
    #[serde(default)] pub data: String,
}

#[derive(Clone, Debug, Serialize, Deserialize, Default)]
pub struct RadarData {
    #[serde(default)] pub frames: Vec<RadarFrame>,
    #[serde(default)] pub distance: u32,
    #[serde(default)] pub fetched_at: i64,
}
