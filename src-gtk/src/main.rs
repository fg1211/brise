mod i18n;
mod model;
mod weather;

use base64::Engine;
use gtk4::glib::{self, ControlFlow};
use gtk4::prelude::*;
use gtk4::{gdk, Align, Box, Button, DrawingArea, Entry, Label, Orientation, ScrolledWindow, Stack};
use libadwaita as adw;
use libadwaita::prelude::*;
use model::{City, RadarData, Settings, WeatherData};
use std::cell::RefCell;
use std::collections::HashMap;
use std::rc::Rc;
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::mpsc;
use std::time::Duration;

const CSS: &str = r#"
.brise-sidebar { background: alpha(currentColor, 0.03); }
.brise-temp { font-size: 72px; font-weight: 800; letter-spacing: -4px; }
.brise-condition { font-size: 20px; font-weight: 600; }
.brise-place { font-size: 26px; font-weight: 700; }
.brise-muted { opacity: 0.7; font-size: 12px; }
.brise-card { padding: 14px; border-radius: 14px; background: alpha(currentColor, 0.055); }
.brise-hour { min-width: 76px; }
.brise-day { padding: 8px 0; border-bottom: 1px solid alpha(currentColor, 0.12); }
.brise-nav.active { background: alpha(currentColor, 0.12); }
.brise-fav { padding: 8px; border-radius: 10px; }
.brise-fav.active { background: alpha(currentColor, 0.14); }
"#;

#[derive(Default)]
struct AppState {
    settings: Settings,
    cities: Vec<City>,
    favorites: Vec<String>,
    selected_id: String,
    weather: HashMap<String, WeatherData>,
    radar: Option<RadarData>,
    radar_city: String,
    radar_frame: usize,
}

#[derive(Clone)]
struct Ui {
    state: Rc<RefCell<AppState>>,
    favorites_box: Box,
    search_entry: Entry,
    search_box: Box,
    stack: Stack,
    weather_box: Box,
    radar_box: Box,
    cities_box: Box,
    settings_box: Box,
    title: adw::WindowTitle,
    status: Label,
    refresh_button: Button,
    nav_buttons: Rc<RefCell<Vec<Button>>>,
    search_generation: Rc<AtomicU64>,
    radar_generation: Rc<AtomicU64>,
}

fn main() {
    let app = adw::Application::builder()
        .application_id("de.brise.wetter.v2")
        .build();
    app.connect_activate(build_ui);
    app.run();
}

fn build_ui(app: &adw::Application) {
    let provider = gtk4::CssProvider::new();
    provider.load_from_string(CSS);
    if let Some(display) = gdk::Display::default() {
        gtk4::style_context_add_provider_for_display(
            &display, &provider, gtk4::STYLE_PROVIDER_PRIORITY_APPLICATION,
        );
    }

    let settings = Settings::load();
    apply_theme(&settings);
    let mut cities = model::builtin_cities();
    let mut custom = model::load_custom_cities();
    cities.append(&mut custom);
    let favorites = model::load_favorites();
    let selected_id = {
        let stored = model::load_selected_city();
        if cities.iter().any(|c| c.id == stored) { stored } else { "berlin".into() }
    };
    let state = Rc::new(RefCell::new(AppState {
        settings, cities, favorites, selected_id,
        ..Default::default()
    }));

    let window = adw::ApplicationWindow::builder()
        .application(app)
        .title("Brise")
        .default_width(1180)
        .default_height(780)
        .build();

    let header = adw::HeaderBar::new();
    let title = adw::WindowTitle::new("Brise", "");
    header.set_title_widget(Some(&title));
    let status = Label::new(Some(""));
    status.add_css_class("brise-muted");
    header.pack_end(&status);

    let nav_buttons = Rc::new(RefCell::new(Vec::new()));
    for (_, text) in [
        ("weather", "Weather"), ("radar", "Radar"), ("cities", "Cities"), ("settings", "Settings"),
    ] {
        let button = Button::with_label(&i18n::tr(&state.borrow().settings.language, text));
        header.pack_start(&button);
        nav_buttons.borrow_mut().push(button);
    }

    let refresh = Button::with_label(&i18n::tr(&state.borrow().settings.language, "Refresh"));
    header.pack_end(&refresh);

    let sidebar = Box::new(Orientation::Vertical, 10);
    sidebar.set_width_request(278);
    sidebar.add_css_class("brise-sidebar");
    sidebar.set_margin_top(12);
    sidebar.set_margin_bottom(12);
    sidebar.set_margin_start(12);
    sidebar.set_margin_end(12);

    let search = Entry::new();
    search.set_placeholder_text(Some(&i18n::tr(&state.borrow().settings.language, "Search worldwide")));
    sidebar.append(&search);

    let search_scroll = ScrolledWindow::new();
    search_scroll.set_max_content_height(260);
    search_scroll.set_propagate_natural_height(true);
    let search_box = Box::new(Orientation::Vertical, 4);
    search_scroll.set_child(Some(&search_box));
    sidebar.append(&search_scroll);

    let fav_heading = Label::new(Some(&i18n::tr(&state.borrow().settings.language, "Your places")));
    fav_heading.set_halign(Align::Start);
    fav_heading.add_css_class("brise-muted");
    sidebar.append(&fav_heading);

    let fav_scroll = ScrolledWindow::new();
    fav_scroll.set_vexpand(true);
    let favorites_box = Box::new(Orientation::Vertical, 4);
    fav_scroll.set_child(Some(&favorites_box));
    sidebar.append(&fav_scroll);

    let stack = Stack::new();
    stack.set_hexpand(true);
    stack.set_vexpand(true);

    let weather_scroll = ScrolledWindow::new();
    weather_scroll.set_vexpand(true);
    let weather_box = Box::new(Orientation::Vertical, 18);
    weather_box.set_margin_top(22);
    weather_box.set_margin_bottom(28);
    weather_box.set_margin_start(28);
    weather_box.set_margin_end(28);
    weather_scroll.set_child(Some(&weather_box));
    stack.add_titled(&weather_scroll, Some("weather"), "Weather");

    let radar_box = Box::new(Orientation::Vertical, 12);
    radar_box.set_margin_top(18);
    radar_box.set_margin_bottom(18);
    radar_box.set_margin_start(18);
    radar_box.set_margin_end(18);
    stack.add_titled(&radar_box, Some("radar"), "Radar");

    let cities_scroll = ScrolledWindow::new();
    let cities_box = Box::new(Orientation::Vertical, 6);
    cities_box.set_margin_top(18);
    cities_box.set_margin_bottom(18);
    cities_box.set_margin_start(28);
    cities_box.set_margin_end(28);
    cities_scroll.set_child(Some(&cities_box));
    stack.add_titled(&cities_scroll, Some("cities"), "Cities");

    let settings_scroll = ScrolledWindow::new();
    let settings_box = Box::new(Orientation::Vertical, 8);
    settings_box.set_margin_top(18);
    settings_box.set_margin_bottom(18);
    settings_box.set_margin_start(28);
    settings_box.set_margin_end(28);
    settings_scroll.set_child(Some(&settings_box));
    stack.add_titled(&settings_scroll, Some("settings"), "Settings");

    let root = Box::new(Orientation::Horizontal, 0);
    root.append(&sidebar);
    root.append(&stack);

    let toolbar = adw::ToolbarView::new();
    toolbar.add_top_bar(&header);
    toolbar.set_content(Some(&root));
    window.set_content(Some(&toolbar));

    let ui = Ui {
        state: state.clone(), favorites_box, search_entry: search, search_box,
        stack: stack.clone(), weather_box, radar_box, cities_box, settings_box,
        title, status, refresh_button: refresh.clone(), nav_buttons,
        search_generation: Rc::new(AtomicU64::new(0)),
        radar_generation: Rc::new(AtomicU64::new(0)),
    };

    let pages = ["weather", "radar", "cities", "settings"];
    for (index, button) in ui.nav_buttons.borrow().iter().enumerate() {
        let page = pages[index];
        let stack = stack.clone();
        let ui = ui.clone();
        button.connect_clicked(move |_| {
            stack.set_visible_child_name(page);
            for (i, b) in ui.nav_buttons.borrow().iter().enumerate() {
                if i == index { b.add_css_class("active"); }
                else { b.remove_css_class("active"); }
            }
            match page {
                "cities" => render_cities(&ui),
                "radar" => render_radar(&ui),
                "settings" => render_settings(&ui),
                _ => {}
            }
        });
    }
    if let Some(button) = ui.nav_buttons.borrow().first() { button.add_css_class("active"); }

    let ui_search = ui.clone();
    ui.search_entry.connect_changed(move |entry| {
        let query = entry.text().to_string();
        let generation = ui_search.search_generation.fetch_add(1, Ordering::SeqCst) + 1;
        let language = ui_search.state.borrow().settings.language.clone();
        let ui_done = ui_search.clone();
        spawn(move || weather::search_places(&query, &language), move |result| {
            if ui_done.search_generation.load(Ordering::SeqCst) != generation { return; }
            render_search_results(&ui_done, result);
        });
    });
    ui.search_entry.connect_activate(|_| {});

    let ui_refresh = ui.clone();
    refresh.connect_clicked(move |_| {
        let city = current_city(&ui_refresh.state);
        load_weather(&ui_refresh, &city, true);
    });

    window.present();
    render_favorites(&ui);
    let city = current_city(&ui.state);
    set_title(&ui, &city);
    render_weather(&ui);
    load_weather(&ui, &city, false);
}

fn spawn<T: Send + 'static, F: FnOnce(T) + 'static>(work: impl FnOnce() -> T + Send + 'static, done: F) {
    let (tx, rx) = mpsc::channel();
    std::thread::spawn(move || { let _ = tx.send(work()); });
    let rx = RefCell::new(rx);
    let mut done = Some(done);
    glib::timeout_add_local(Duration::from_millis(30), move || {
        match rx.borrow_mut().try_recv() {
            Ok(value) => {
                if let Some(callback) = done.take() { callback(value); }
                ControlFlow::Break
            }
            Err(mpsc::TryRecvError::Empty) => ControlFlow::Continue,
            Err(_) => ControlFlow::Break,
        }
    });
}

fn current_city(state: &Rc<RefCell<AppState>>) -> City {
    let s = state.borrow();
    s.cities.iter().find(|c| c.id == s.selected_id).cloned()
        .or_else(|| s.cities.first().cloned())
        .unwrap_or_else(|| model::builtin_cities()[0].clone())
}

fn apply_theme(settings: &Settings) {
    let manager = adw::StyleManager::default();
    let scheme = match settings.theme.as_str() {
        "light" => adw::ColorScheme::ForceLight,
        "dark" => adw::ColorScheme::ForceDark,
        _ => adw::ColorScheme::Default,
    };
    manager.set_color_scheme(scheme);
}

fn temp(value: f64, settings: &Settings) -> String {
    if settings.temp_unit.eq_ignore_ascii_case("f") {
        format!("{:.0}°F", value * 9.0 / 5.0 + 32.0)
    } else {
        format!("{:.0}°C", value)
    }
}

fn short_time(value: &str) -> String {
    if value.len() >= 16 { value[11..16].to_string() } else { value.to_string() }
}

fn short_date(value: &str) -> String {
    if value.len() >= 10 { value[5..10].to_string() } else { value.to_string() }
}

fn label(text: impl Into<String>) -> Label {
    Label::new(Some(&text.into()))
}

fn set_title(ui: &Ui, city: &City) {
    ui.title.set_subtitle(&format!("{}, {}", city.name, city.state));
    let language = ui.state.borrow().settings.language.clone();
    ui.status.set_label(&i18n::tr(&language, if ui.state.borrow().settings.uses_dwd(city) { "German Weather Service (DWD)" } else { "Open-Meteo" }));
}

fn render_favorites(ui: &Ui) {
    while let Some(child) = ui.favorites_box.first_child() { ui.favorites_box.remove(&child); }
    let language = ui.state.borrow().settings.language.clone();
    let (favorites, selected, weather) = {
        let s = ui.state.borrow();
        (s.favorites.clone(), s.selected_id.clone(), s.weather.clone())
    };
    if favorites.is_empty() {
        let empty = label(i18n::tr(&language, "No places yet — search worldwide and tap the star."));
        empty.set_wrap(true);
        empty.add_css_class("brise-muted");
        ui.favorites_box.append(&empty);
        return;
    }
    for id in favorites {
        let city = { ui.state.borrow().cities.iter().find(|c| c.id == id).cloned() };
        let city = match city { Some(c) => c, None => continue };
        let row = Box::new(Orientation::Horizontal, 6);
        row.add_css_class("brise-fav");
        if id == selected { row.add_css_class("active"); }
        let name = Button::with_label(&city.name);
        name.set_hexpand(true);
        name.set_halign(Align::Start);
        let ui_select = ui.clone();
        let city_id = city.id.clone();
        name.connect_clicked(move |_| select_city(&ui_select, &city_id));
        row.append(&name);
        if let Some(data) = weather.get(&id) {
            let t = label(temp(data.temperature, &ui.state.borrow().settings));
            t.add_css_class("brise-muted");
            row.append(&t);
        }
        let remove = Button::with_label("×");
        remove.add_css_class("flat");
        let ui_remove = ui.clone();
        let remove_id = city.id.clone();
        remove.connect_clicked(move |_| {
            let mut s = ui_remove.state.borrow_mut();
            s.favorites.retain(|f| f != &remove_id);
            model::save_favorites(&s.favorites);
            drop(s);
            render_favorites(&ui_remove);
            render_weather(&ui_remove);
        });
        row.append(&remove);
        ui.favorites_box.append(&row);
    }
}

fn render_search_results(ui: &Ui, result: Result<Vec<City>, String>) {
    while let Some(child) = ui.search_box.first_child() { ui.search_box.remove(&child); }
    match result {
        Ok(cities) => {
            for city in cities.into_iter().take(12) {
                let button = Button::with_label(&format!("{} — {}, {}", city.name, city.state, city.country));
                button.set_halign(Align::Start);
                let ui_city = ui.clone();
                button.connect_clicked(move |_| {
                    register_city(&ui_city, &city);
                    select_city(&ui_city, &city.id);
                });
                ui.search_box.append(&button);
            }
        }
        Err(error) => {
            let message = label(error);
            message.add_css_class("brise-muted");
            ui.search_box.append(&message);
        }
    }
}

fn register_city(ui: &Ui, city: &City) {
    let mut s = ui.state.borrow_mut();
    if s.cities.iter().any(|c| c.id == city.id) { return; }
    let mut saved: Vec<City> = s.cities.iter().filter(|c| c.custom).cloned().collect();
    saved.push(city.clone());
    model::save_custom_cities(&saved);
    s.cities.push(city.clone());
}

fn select_city(ui: &Ui, id: &str) {
    {
        let mut s = ui.state.borrow_mut();
        s.selected_id = id.to_string();
        model::save_selected_city(id);
    }
    let city = current_city(&ui.state);
    set_title(ui, &city);
    render_favorites(ui);
    render_weather(ui);
    if !ui.state.borrow().weather.contains_key(id) { load_weather(ui, &city, false); }
}

fn load_weather(ui: &Ui, city: &City, force: bool) {
    ui.status.set_label(&i18n::tr(&ui.state.borrow().settings.language, "Loading weather …"));
    let settings = ui.state.borrow().settings.clone();
    let owned_city = city.clone();
    let ui_thread = ui.clone();
    spawn(
        move || weather::fetch_weather(&owned_city, &settings, force),
        move |result| {
            match result {
                Ok(data) => {
                    let city_id = data.city_id.clone();
                    ui_thread.state.borrow_mut().weather.insert(city_id, data);
                }
                Err(error) => ui_thread.status.set_label(&format!("{}: {}", i18n::tr(&ui_thread.state.borrow().settings.language, "Weather data could not be loaded."), error)),
            }
            render_favorites(&ui_thread);
            if ui_thread.stack.visible_child_name().as_deref() == Some("weather") { render_weather(&ui_thread); }
        },
    );
}

fn render_weather(ui: &Ui) {
    while let Some(child) = ui.weather_box.first_child() { ui.weather_box.remove(&child); }
    let city = current_city(&ui.state);
    let language = ui.state.borrow().settings.language.clone();
    let settings = ui.state.borrow().settings.clone();
    let data = ui.state.borrow().weather.get(&city.id).cloned();

    let place = label(format!("{}, {} · {}", city.name, city.state, city.country));
    place.add_css_class("brise-place");
    ui.weather_box.append(&place);

    match data {
        None => {
            let loading = label(i18n::tr(&language, "Loading weather …"));
            loading.add_css_class("brise-muted");
            ui.weather_box.append(&loading);
        }
        Some(weather) => {
            let card = Box::new(Orientation::Vertical, 8);
            card.add_css_class("brise-card");
            let temp_label = label(temp(weather.temperature, &settings));
            temp_label.add_css_class("brise-temp");
            card.append(&temp_label);
            let condition = label(i18n::condition(&language, &weather.condition, &weather.icon));
            condition.add_css_class("brise-condition");
            card.append(&condition);
            let favorite = if ui.state.borrow().favorites.contains(&city.id) { "★" } else { "☆" };
            let fav = Button::with_label(favorite);
            fav.set_halign(Align::Start);
            let ui_fav = ui.clone();
            let fav_id = city.id.clone();
            fav.connect_clicked(move |_| {
                let is_favorite = ui_fav.state.borrow().favorites.contains(&fav_id);
                {
                    let mut s = ui_fav.state.borrow_mut();
                    if is_favorite { s.favorites.retain(|f| f != &fav_id); }
                    else if !s.favorites.contains(&fav_id) { s.favorites.push(fav_id.clone()); }
                    model::save_favorites(&s.favorites);
                }
                render_favorites(&ui_fav);
                render_weather(&ui_fav);
            });
            card.append(&fav);
            ui.weather_box.append(&card);

            let details = Box::new(Orientation::Vertical, 5);
            details.add_css_class("brise-card");
            let source = i18n::tr(&language, "Source");
            let station = i18n::tr(&language, "Station");
            details.append(&label(format!("{source}: {}", weather.provider)));
            details.append(&label(format!("{station}: {}", weather.station)));
            details.append(&label(format!("{}: {}", i18n::tr(&language, "Observed"), short_time(&weather.observed_at))));
            if let Some(v) = weather.humidity { details.append(&label(format!("{}: {:.0} %", i18n::tr(&language, "Humidity"), v))); }
            if let Some(v) = weather.wind_speed { details.append(&label(format!("{}: {:.0} {}", i18n::tr(&language, "Wind"), v, i18n::tr(&language, if settings.wind_unit.eq_ignore_ascii_case("mph") { "mph" } else { "km/h" })))); }
            if let Some(v) = weather.pressure { details.append(&label(format!("{}: {:.0} hPa", i18n::tr(&language, "Pressure"), v))); }
            ui.weather_box.append(&details);

            if !weather.alerts.is_empty() {
                let alerts = Box::new(Orientation::Vertical, 4);
                alerts.add_css_class("brise-card");
                alerts.append(&label(i18n::tr(&language, "Alerts")));
                for alert in &weather.alerts {
                    alerts.append(&label(format!("{}: {}", alert.event, alert.headline)));
                }
                ui.weather_box.append(&alerts);
            }

            ui.weather_box.append(&label(i18n::tr(&language, "Next hours")));
            let hours = Box::new(Orientation::Horizontal, 8);
            for hour in weather.hours.iter().take(12) {
                let cell = Box::new(Orientation::Vertical, 4);
                cell.add_css_class("brise-card");
                cell.add_css_class("brise-hour");
                cell.append(&label(short_time(&hour.timestamp)));
                cell.append(&label(temp(hour.temperature, &settings)));
                cell.append(&label(i18n::condition(&language, &hour.condition, &hour.icon)));
                hours.append(&cell);
            }
            ui.weather_box.append(&hours);

            ui.weather_box.append(&label(i18n::tr(&language, "Next days")));
            for day in weather.days.iter().take(7) {
                let row = Box::new(Orientation::Horizontal, 12);
                row.add_css_class("brise-day");
                row.append(&label(short_date(&day.date)));
                row.append(&label(i18n::condition(&language, &day.condition, &day.icon)));
                row.append(&label(format!("{:.0}° / {:.0}°", day.high, day.low)));
                ui.weather_box.append(&row);
            }

            if weather.stale {
                let stale = label(i18n::tr(&language, "Offline data"));
                stale.add_css_class("brise-muted");
                ui.weather_box.append(&stale);
            }
        }
    }
}

fn render_radar(ui: &Ui) {
    while let Some(child) = ui.radar_box.first_child() { ui.radar_box.remove(&child); }
    let city = current_city(&ui.state);
    let language = ui.state.borrow().settings.language.clone();
    if !ui.state.borrow().settings.uses_dwd(&city) {
        ui.radar_box.append(&label(i18n::tr(&language, "Radar is only available for places in Germany.")));
        return;
    }
    let area = DrawingArea::new();
    area.set_hexpand(true);
    area.set_vexpand(true);
    area.set_content_height(520);
    area.set_content_width(720);
    let radar_state = ui.state.clone();
    area.set_draw_func(move |_, cr, width, height| {
        let s = radar_state.borrow();
        if let Some(radar) = &s.radar {
            if let Some(frame) = radar.frames.get(s.radar_frame.min(radar.frames.len().saturating_sub(1))) {
                if let Ok(values) = base64::engine::general_purpose::STANDARD.decode(&frame.data) {
                    let cw = width as f64 / frame.width.max(1) as f64;
                    let ch = height as f64 / frame.height.max(1) as f64;
                    for (index, value) in values.iter().enumerate() {
                        if *value == 0 { continue; }
                        let x = (index % frame.width) as f64 * cw;
                        let y = (index / frame.width) as f64 * ch;
                        let normalized = (*value as f64 / 255.0).min(1.0);
                        cr.set_source_rgba(0.1 + normalized, 0.55 - normalized * 0.4, 1.0 - normalized, 0.85);
                        cr.rectangle(x, y, cw + 0.6, ch + 0.6);
                        let _ = cr.fill();
                    }
                }
            }
        }
    });
    ui.radar_box.append(&area);

    let generation = ui.radar_generation.fetch_add(1, Ordering::SeqCst) + 1;
    let ui_timer = ui.clone();
    glib::timeout_add_local(Duration::from_millis(650), move || {
        if ui_timer.radar_generation.load(Ordering::SeqCst) != generation { return ControlFlow::Break; }
        let frames = {
            let mut s = ui_timer.state.borrow_mut();
            match &s.radar {
                Some(radar) if radar.frames.len() > 1 => {
                    s.radar_frame = (s.radar_frame + 1) % radar.frames.len();
                    Some(())
                }
                _ => None,
            }
        };
        if frames.is_some() { ui_timer.radar_box.queue_draw(); }
        ControlFlow::Continue
    });

    let needs_fetch = {
        let s = ui.state.borrow();
        s.radar.is_none() || s.radar_city != city.id
    };
    if needs_fetch {
        let ui_load = ui.clone();
        let city_id = city.id.clone();
        spawn(move || weather::fetch_radar(&city, false), move |result| {
            match result {
                Ok(radar) => {
                    {
                        let mut s = ui_load.state.borrow_mut();
                        s.radar = Some(radar);
                        s.radar_city = city_id;
                        s.radar_frame = 0;
                    }
                    ui_load.radar_box.queue_draw();
                }
                Err(error) => ui_load.status.set_label(&error),
            }
        });
    }
}

fn render_cities(ui: &Ui) {
    while let Some(child) = ui.cities_box.first_child() { ui.cities_box.remove(&child); }
    let language = ui.state.borrow().settings.language.clone();
    ui.cities_box.append(&label(i18n::tr(&language, "City comparison")));
    let (cities, settings) = {
        let s = ui.state.borrow();
        let worldwide = s.settings.country == "ALL";
        let mut list: Vec<City> = s.cities.iter()
            .filter(|c| worldwide || c.country.eq_ignore_ascii_case("DE"))
            .cloned().collect();
        list.truncate(20);
        (list, s.settings.clone())
    };
    let ui_cities = ui.clone();
    spawn(move || {
        cities.iter().map(|city| {
            weather::fetch_weather(city, &settings, false)
                .ok()
                .map(|data| (city.clone(), data.temperature))
        }).flatten().collect::<Vec<_>>()
    }, move |mut rows| {
        rows.sort_by(|a, b| b.1.partial_cmp(&a.1).unwrap_or(std::cmp::Ordering::Equal));
        ui_cities.cities_box.append(&label(""));
        for (city, temperature) in rows {
            let row = Box::new(Orientation::Horizontal, 12);
            row.add_css_class("brise-day");
            let button = Button::with_label(&city.name);
            let ui_row = ui_cities.clone();
            let id = city.id.clone();
            button.connect_clicked(move |_| select_city(&ui_row, &id));
            row.append(&button);
            row.append(&label(&format!("{:.0}°C", temperature)));
            ui_cities.cities_box.append(&row);
        }
    });
}

#[allow(deprecated)]
fn add_combo<F: Fn(&str) + 'static>(
    ui: &Ui,
    language: &str,
    title: &str,
    options: &[(&str, &str)],
    active: &str,
    apply: F,
) {
    ui.settings_box.append(&label(i18n::tr(language, title)));
    let combo = gtk4::ComboBoxText::new();
    for (id, text) in options { combo.append(Some(id), &i18n::tr(language, text)); }
    combo.set_active_id(Some(active));
    let combo_ui = ui.clone();
    combo.connect_changed(move |c| {
        if let Some(id) = c.active_id() { apply(&id); }
        render_settings(&combo_ui);
    });
    ui.settings_box.append(&combo);
}

fn update_static_labels(ui: &Ui) {
    let language = ui.state.borrow().settings.language.clone();
    let titles = ["Weather", "Radar", "Cities", "Settings"];
    for (index, button) in ui.nav_buttons.borrow().iter().enumerate() {
        button.set_label(&i18n::tr(&language, titles[index]));
    }
    ui.search_entry.set_placeholder_text(Some(&i18n::tr(&language, "Search worldwide")));
    ui.refresh_button.set_label(&i18n::tr(&language, "Refresh"));
}

fn render_settings(ui: &Ui) {
    while let Some(child) = ui.settings_box.first_child() { ui.settings_box.remove(&child); }
    let language = ui.state.borrow().settings.language.clone();
    let settings = ui.state.borrow().settings.clone();

    add_combo(ui, &language, "Language", &[("de", "German"), ("en", "English"), ("nl", "Dutch")], &settings.language, {
        let state = ui.state.clone();
        let ui_labels = ui.clone();
        move |value: &str| {
            state.borrow_mut().settings.language = value.to_string();
            state.borrow().settings.save();
            update_static_labels(&ui_labels);
            render_favorites(&ui_labels);
            render_weather(&ui_labels);
        }
    });
    add_combo(ui, &language, "Country", &[("DE", "Germany"), ("ALL", "Worldwide")], &settings.country, {
        let state = ui.state.clone();
        move |value: &str| {
            let mut settings = state.borrow_mut();
            settings.settings.country = value.to_string();
            if value == "ALL" { settings.settings.provider = "open-meteo".into(); }
            settings.settings.save();
        }
    });
    add_combo(ui, &language, "Weather provider", &[("dwd", "German Weather Service (DWD)"), ("open-meteo", "Open-Meteo")], &settings.provider, {
        let state = ui.state.clone();
        move |value: &str| {
            let mut settings = state.borrow_mut();
            settings.settings.provider = value.to_string();
            settings.settings.save();
        }
    });
    add_combo(ui, &language, "Theme", &[("system", "System"), ("light", "Light"), ("dark", "Dark")], &settings.theme, {
        let state = ui.state.clone();
        move |value: &str| {
            state.borrow_mut().settings.theme = value.to_string();
            let theme = state.borrow().settings.clone();
            theme.save();
            apply_theme(&theme);
        }
    });
    add_combo(ui, &language, "Units", &[("c", "Celsius"), ("f", "Fahrenheit")], &settings.temp_unit, {
        let state = ui.state.clone();
        let ui_units = ui.clone();
        move |value: &str| {
            state.borrow_mut().settings.temp_unit = value.to_string();
            state.borrow().settings.save();
            render_weather(&ui_units);
        }
    });
    add_combo(ui, &language, "Refresh interval", &[("5", "5 minutes"), ("10", "10 minutes"), ("30", "30 minutes"), ("0", "Manual")], &settings.refresh_minutes.to_string(), {
        let state = ui.state.clone();
        move |value: &str| {
            state.borrow_mut().settings.refresh_minutes = value.parse().unwrap_or(10);
            state.borrow().settings.save();
        }
    });
}
