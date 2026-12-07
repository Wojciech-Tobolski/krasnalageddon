fn main() {
    // sqlx::migrate! embeds the SQL files at compile time but does not watch them.
    println!("cargo:rerun-if-changed=../database/migrations");
}
