use alloy::primitives::Address;

use crate::utils::{config::Config, settings::Settings};

fn env_var(id: &str) -> Option<String> {
    std::env::var(id)
        .inspect_err(|e| {
            log::warn!("Could not read env var {id}: {e}");
        })
        .ok()
}

pub fn hostname() -> String {
    env_var("HOSTNAME").unwrap_or(String::from("0.0.0.0"))
}

pub fn port() -> String {
    env_var("PORT").unwrap_or(String::from("34402"))
}

pub fn database() -> String {
    env_var("DATABASE").unwrap_or("postgres:xnode-monetization?host=/run/postgresql".to_string())
}

pub fn config() -> Config {
    serde_json::from_str(
        env_var("XNODE_MONETIZATION_CONFIG")
        .expect("No XNODE_MONETIZATION_CONFIG provided.")
    ).unwrap_or_else(|e| {
        panic!(
            "Could not parse XNODE_MONETIZATION_CONFIG: {e}"
        )
    })
}
pub fn settings() -> Settings {
    serde_json::from_str(
        env_var("XNODE_MONETIZATION_SETTINGS")
        .expect("No XNODE_MONETIZATION_SETTINGS provided.")
    ).unwrap_or_else(|e| {
        panic!(
            "Could not parse XNODE_MONETIZATION_SETTINGS: {e}"
        )
    })
}