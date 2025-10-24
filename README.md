Agricultural Insurance Smart Contract
Contract Overview
The agricultural-insurance.clar smart contract, built for the Stacks blockchain using Clarity, implements a decentralized parametric insurance system for agriculture. It automates payouts to farmers based on weather conditions (e.g., drought), using oracle-submitted data to trigger payments when predefined conditions are met (e.g., rainfall below a threshold). The contract manages farmer policies, a liquidity pool for payouts, and ensures secure, transparent fund handling, leveraging Stacks’ Bitcoin anchoring for immutability.
Purpose
The contract addresses delays and disputes in traditional agricultural insurance by:

Allowing farmers to enroll in policies with customizable premiums, coverage amounts, and rainfall thresholds.
Enabling liquidity providers to fund a pool for payouts.
Using oracles to submit weather data (rainfall in mm) to trigger automatic payouts when conditions indicate a loss (e.g., drought).
Ensuring only authorized parties (e.g., contract owner, oracle) perform sensitive actions.

Data Structures
Maps

policies:

Key: { farmer: principal }
Value: {
  premium: uint,              ;; Premium paid by farmer (in STX)
  coverage-amount: uint,      ;; Payout amount if conditions are met
  rainfall-threshold-mm: uint,;; Rainfall threshold for payout (e.g., 50mm)
  enrolled: bool,            ;; Enrollment status
  claimed: bool              ;; Whether payout was claimed
}


Stores policy details for each farmer.


liquidity-pool:

Key: { pool-id: uint }
Value:{
  total-funds: uint,         ;; Total funds in the pool
  locked-funds: uint         ;; Funds reserved for payouts
}


Tracks funds available for payouts.



Variables

pool-counter: uint: Tracks the number of liquidity pools (incremented per deposit).
oracle-address: principal: Address of the trusted oracle submitting weather data.
CONTRACT_OWNER: principal: The deployer of the contract, with administrative privileges.

Constants

Error codes: ERR_NOT_AUTHORIZED, ERR_ALREADY_ENROLLED, ERR_NOT_ENROLLED, ERR_INSUFFICIENT_FUNDS, ERR_INVALID_CONDITION, ERR_ALREADY_CLAIMED.

Functions
Public Functions

(deposit-liquidity (amount uint))

Purpose: Allows liquidity providers to deposit funds into a pool to support payouts.
Behavior: Transfers amount STX to the contract and updates or creates a liquidity pool entry. Increments pool-counter for new pools.
Errors: Returns ERR_INSUFFICIENT_FUNDS if amount is zero.
Example: (deposit-liquidity u1000) adds 1000 STX to the pool.


(enroll-farmer (premium uint) (coverage-amount uint) (rainfall-threshold-mm uint))

Purpose: Enrolls a farmer in an insurance policy by paying a premium.
Behavior: Transfers premium STX to the contract and records the policy with coverage-amount and rainfall-threshold-mm.
Errors: Returns ERR_ALREADY_ENROLLED if the farmer is already enrolled.
Example: (enroll-farmer u100 u500 u50) enrolls a farmer with a 100 STX premium, 500 STX coverage, and 50mm rainfall threshold.


(submit-weather-data (farmer principal) (rainfall-mm uint))

Purpose: Allows the oracle to submit rainfall data to trigger payouts.
Behavior: If the caller is the oracle and rainfall-mm is below the farmer’s policy threshold (and no prior claim), transfers coverage-amount STX to the farmer and marks the policy as claimed.
Errors: Returns ERR_NOT_AUTHORIZED (non-oracle caller), ERR_NOT_ENROLLED (invalid farmer), or ERR_INVALID_CONDITION (rainfall above threshold or already claimed).
Example: (submit-weather-data 'ST1PQHQKV0RJXZHJ1DA5G6157GO1F2MC6A8RPXY u40) triggers a payout if the threshold is 50mm.


(set-oracle-address (new-oracle principal))

Purpose: Updates the oracle address (contract owner only).
Behavior: Sets oracle-address to new-oracle.
Errors: Returns ERR_NOT_AUTHORIZED if the caller is not the contract owner.
Example: (set-oracle-address 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6EEG4G0D0SL).


(withdraw-liquidity (pool-id uint) (amount uint))

Purpose: Allows the contract owner to withdraw unlocked funds from a liquidity pool.
Behavior: Transfers amount STX to the owner if sufficient unlocked funds exist.
Errors: Returns ERR_NOT_AUTHORIZED (non-owner), ERR_NOT_FOUND (invalid pool), or ERR_INSUFFICIENT_FUNDS (insufficient unlocked funds).
Example: (withdraw-liquidity u0 u500) withdraws 500 STX from pool 0.



Read-Only Functions

(get-policy (farmer principal))

Purpose: Retrieves a farmer’s policy details.
Returns: The policy map entry or none if not enrolled.
Example: (get-policy 'ST1PQHQKV0RJXZHJ1DA5G6157GO1F2MC6A8RPXY).


(get-liquidity-pool (pool-id uint))

Purpose: Retrieves details of a liquidity pool.
Returns: The pool map entry or none if not found.
Example: (get-liquidity-pool u0).



Security and Design Notes

Access Control: Only the oracle can submit weather data, and only the contract owner can update the oracle address or withdraw funds.
Fund Safety: Premiums and liquidity are held in the contract, with payouts only triggered by valid oracle data. Withdrawals are restricted to unlocked funds.
Limitations: The contract assumes a trusted oracle. In production, a decentralized oracle (e.g., Chainlink on Stacks, if available) should be integrated.
Stacks Benefits: Bitcoin anchoring ensures immutable records, and Stacks’ fast transactions enable rapid payouts.

Future Enhancements

Support multiple weather conditions (e.g., temperature, flooding).
Implement dynamic premium calculations based on risk models.
Add a mechanism to lock funds during active policy periods.
Integrate decentralized oracles for trustless weather data.

License
MIT License. See LICENSE file for details.