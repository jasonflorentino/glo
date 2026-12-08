pub type Config {
  Config(log_level: String, port: Int)
}

pub fn load() -> Result(Config, String) {
  let port = 3000
  // or "debug"
  let log_level = "info"
  Ok(Config(log_level:, port:))
}
