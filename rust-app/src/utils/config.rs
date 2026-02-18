use std::collections::HashMap;

pub type ChanId = String;
#[derive(Serialize, Deserialize)]
pub struct Config {
    pub eth: HashMap<String, EthConfig>,
    pub reown_project_id: String
}

#[derive(Serialize, Deserialize)]
pub struct EthConfig {
    pub rpc: String
}