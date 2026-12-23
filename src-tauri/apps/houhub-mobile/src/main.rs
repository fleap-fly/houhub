// The desktop build, for working on the app without a phone.
#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

fn main() {
    houhub_mobile_lib::run()
}
