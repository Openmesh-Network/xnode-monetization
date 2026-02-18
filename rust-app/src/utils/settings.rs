use std::collections::HashMap;

use alloy::primitives::Address;

#[derive(Serialize, Deserialize)]
pub struct Settings {
    pub bundles: Vec<BundleSettings>,
    pub receiver: ReceiverSettings,
}

pub type Resource = String;
#[derive(Serialize, Deserialize)]
pub struct BundleSettings {
    pub resources: HashMap<Resource, i64>,
    pub payment_methods: Vec<PaymentMethodSettings>,
}

// TODO map based on type (e.g. "eth:erc20") ? 
#[derive(Serialize, Deserialize)]
pub enum PaymentMethodSettings {
    EthERC20 { chain_id: i64, token: Address, amount: i64 }
}


pub type ChainId = String;
#[derive(Serialize, Deserialize)]
pub struct ReceiverSettings {
    pub eth: HashMap<ChainId, Address>
}