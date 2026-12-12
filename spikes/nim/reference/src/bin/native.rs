use std::io::BufRead;
use player_reference as app;
fn main() {
    for line in std::io::stdin().lock().lines() {
        println!("{}\n====", app::step_str(&line.unwrap()));
    }
}
