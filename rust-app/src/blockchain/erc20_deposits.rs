use alloy::{primitives::Address, providers::Provider, sol};
use futures_util::StreamExt;

use crate::{
    database::{Database, credits::DatabaseCredits, erc20_deposits::DatabaseErc20Deposits, tokenized_server::Chain},
    utils::{
        decimals::from_n_to_6_decimals, env::{deposit, settings, usdc}, settings::{ChainId, PaymentMethodSettings}, time::get_time_i64
    },
};

sol! {
    #[sol(rpc)]
    contract ERC20 {
        event Transfer(address indexed from, address indexed to, uint256 value);
    }
}

pub async fn event_listeners<P: Provider>(providers: HashMap<ChainId, P>, database: Database) {
    let settings = settings();
    for (chain_id, provider) in providers.iter() {
        // can we somehow do a batch listen to ERC20 events from different contracts?
        // instead of creating a listener for each (ERC20 contract instance)
        // need to get address in the stream for_each
        // per erc20 need to fetch decimals first as well

        let chain_id = 0; // parse chain_id to i64
        let tokens: Vec<Address> = settings.bundles
            .iter()
            .flat_map(|bundle| bundle.payment_methods)
            .filter_map(|payment_method| 
                match payment_method {
                    PaymentMethodSettings::EthERC20 { chain_id: payment_chain_id, token, amount } => if payment_chain_id == chain_id {Some(token)} else {None},
                    _ => None
                }
            )
            .collect();
        let receiver = settings.receiver.eth.get(chain_id.to_string()).expect(format!("No receiver address for eth chain {chain_id}"));

        let erc20 = ERC20::new(tokens, provider);
        let transfer_stream = erc20
            .Transfer_filter()
            .topic2(receiver)
            .subscribe()
            .await
            .unwrap_or_else(|e| panic!("Could not subscribe to ERC20 transfer event: {e}"))
            .into_stream();

        let token = "";
        let decimals = 18;

        transfer_stream
            .for_each(async |event| match event {
                Ok((
                    event,
                    log,
                )) => {
                    if event.to != receiver {
                        log::warn!("ERC20 transfer to non-deposit address received.");
                        return;
                    }

                    let account = event.from.to_string();
                    let amount: i64 = match from_n_to_6_decimals(event.value, decimals).try_into() {
                        Ok(amount) => amount,
                        Err(e) => {
                            log::error!("Amount {value} ({decimals} decimals) could not be converted into i64: {e}", value = event.value);
                            return;
                        }
                    };
                    let transaction_hash = match log.transaction_hash {
                        Some(transaction_hash) => transaction_hash.to_string(),
                        None => {
                            log::error!("Transaction does not contain transaction_hash");
                            return;
                        }
                    };
                    let log_index: i64 = match log.log_index {
                        Some(log_index) => {match log_index.try_into() {
                            Ok(log_index) => log_index,
                            Err(e) => {
                                log::error!("Log index {log_index} could not be converted into i64: {e}");
                                return;
                            }
                        }},
                        None => {
                            log::error!("Transaction does not contain log_index");
                            return;
                        }
                    };

                    let desposit = DatabaseErc20Deposits {
                        chain_id,
                        token,
                        account,
                        amount,
                        tx_hash,
                        log_index  
                    };
                    if let Err(e) = desposit.insert(&database).await
                    {
                        log::error!("COULD NOT INSERTS DEPOSIT {desposit:?} INTO DATABASE: {e}");
                    }
                }
                Err(e) => {
                    log::warn!("Error polling ERC20 transfer event: {e}")
                }
            })
            .await;
        }
}
