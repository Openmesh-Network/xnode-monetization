use alloy::primitives::U256;

pub fn from_n_to_6_decimals(number: U256, n: i32) -> U256 {
    if n > 6 {
        number / U256::from(10).pow(U256::from(n-6))
    } else {
        number * U256::from(10).pow(U256::from(6-n))
    }
}

pub fn from_6_to_n_decimals(number: U256, n: i32) -> U256 {
    if n > 6 {
        number * U256::from(10).pow(U256::from(n-6))
    } else {
        number / U256::from(10).pow(U256::from(6-n))
    }
}
