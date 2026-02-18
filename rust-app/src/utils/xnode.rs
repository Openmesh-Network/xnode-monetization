use alloy::primitives::Address;

pub fn address_to_xnode_user(address: Address) -> String {
    str_to_xnode_user(address.to_string().as_str())
}

pub fn str_to_xnode_user(address: &str) -> String {
    address.replace("0x", "eth:").to_ascii_lowercase()
}