# 🌊 AquaVault: Ocean-Themed STX Liquidity Protocol

AquaVault is a gamified STX liquidity staking protocol themed around ocean exploration. Users, known as **divers**, deposit STX into **trenches** to earn rewards over **tidal cycles**. Admins, referred to as **Ocean Guardians**, control the protocol’s state, spawning trenches, and managing the ocean’s flow.

---

## ⚙️ Features

* 🌊 **Ocean Trenches**: Liquidity pools with unique IDs, depths, yields, and lock periods.
* 🧜‍♂️ **Divers**: Users deposit STX into trenches and receive pearl shares.
* 🐚 **Pearl Shares**: Representation of a diver’s stake and entitlement to rewards.
* 💰 **Treasure Vault**: Tax collected from withdrawals, owned by the protocol.
* 🌀 **Flow States**: Each trench can be in `flowing`, `staking`, or `resting` mode.
* 🌪️ **Storm Warnings**: Emergency toggle to pause diving operations.
* 🤿 **Smart Dive**: Automatically allocates a diver's STX into the best available trench.
* 📊 **Rich Read-Only Functions**: View stats, diver data, trench info, and projected yields.

---

## 📜 Contract Structure

### Constants

* `MIN-TIDE-DEPTH`: Minimum STX required to dive (`1 STX`).
* `OCEAN-TAX`: 2.5% tax on surfacing STX (expressed in basis points).
* `MAX-TRENCHES`: Maximum number of trenches (`10`).
* `TIDAL-CYCLES`: Number of blocks that define a lock period cycle (`2100`).

### Error Codes

* `ERR-UNAUTHORIZED-DIVER`: Only Ocean Guardian can perform the action.
* `ERR-MINIMUM-TIDE`: STX amount too low.
* `ERR-TRENCH-NOT-FOUND`: Trench ID does not exist.
* `ERR-TRENCH-OVERFLOW`: Trench max depth exceeded.
* `ERR-TREASURE-LOCKED`: Lock period not over.
* `ERR-INSUFFICIENT-CURRENT`: Not enough pearl shares.
* `ERR-REEF-EXISTS`: Trench already exists with the ID.
* `ERR-INVALID-DEPTH`: Invalid stake amount.

---

## 📥 Functions

### 📦 Public Functions

#### ✅ `spawn-trench`

Creates a new trench. Only the `OCEAN-GUARDIAN` can call this.

```clojure
(spawn-trench trench-id coral-reef max-depth lock-tides estimated-yield)
```

#### ✅ `dive-into-trench`

Stake STX into a specific trench.

```clojure
(dive-into-trench trench-id depth)
```

#### ✅ `smart-dive`

Auto-selects the best available trench and dives in.

```clojure
(smart-dive depth)
```

#### ✅ `surface-from-trench`

Withdraw STX and burn pearl shares after lock period.

```clojure
(surface-from-trench trench-id pearls-to-cash)
```

#### ✅ `harvest-treasures`

Log estimated yield without withdrawing.

```clojure
(harvest-treasures trench-id)
```

#### ✅ `update-trench-flow`

Update a trench’s flow state. Only the guardian can call this.

```clojure
(update-trench-flow trench-id new-flow)
```

#### ✅ `toggle-storm-warning`

Pause or resume diving into trenches. Admin-only.

```clojure
(toggle-storm-warning)
```

---

### 📖 Read-Only Functions

#### 📊 `get-ocean-stats`

Returns total protocol stats.

```clojure
(get-ocean-stats)
```

#### 🏝️ `get-trench-info`

Returns full info of a specific trench.

```clojure
(get-trench-info trench-id)
```

#### 🧭 `get-diver-expedition`

Returns diver-specific info in a trench.

```clojure
(get-diver-expedition diver trench-id)
```

#### 💡 `calculate-treasure-yield`

Estimates return for staking a specific amount for a given number of tidal cycles.

```clojure
(calculate-treasure-yield trench-id depth tides)
```

#### 🔎 `get-flowing-trenches`

Returns trench info for trenches 1–3 (expandable).

```clojure
(get-flowing-trenches)
```

---

## 🛠️ Internal Mechanics

### 🧮 Pearl Share Calculation

```clojure
(calculate-pearl-shares depth trench-total total-pearls)
```

Ensures fair proportional distribution. First divers get 1:1 pearls.

---

## 🧰 Data Maps

* `ocean-trenches`: Tracks each trench's status.
* `diver-expeditions`: Stores divers' stake details per trench.
* `trench-performance`: Logs historic yield data per cycle.
* `diver-treasures`: Aggregate data per diver.

---

## 🚨 Admin Roles

### Ocean Guardian

* Can spawn trenches.
* Change flow state.
* Toggle storm warning.

> 👮 Only the address that deployed the contract (`tx-sender` during deployment) is set as `OCEAN-GUARDIAN`.

---

## 🧪 Example Usage

### 1. Spawn Trench (Admin)

```clojure
(spawn-trench u1 { version: 0x00, hashbytes: 0xabc... } u10000000 u2 u500)
```

### 2. Dive Into Trench

```clojure
(dive-into-trench u1 u2000000)
```

### 3. Surface From Trench

```clojure
(surface-from-trench u1 u2000000)
```

---

## 🔐 Security Considerations

* **Storm Warning**: An emergency switch to prevent malicious interactions.
* **Taxation**: 2.5% protocol fee sustains a treasury for protocol growth.
* **Lock Period**: Prevents flash withdrawal exploits and ensures commitment.

---

## 💬 Future Enhancements

* Dynamic trench spawning logic.
* Multi-token trench support.
* Automated performance rebasing.
* Integration with decentralized identity (DID) for diver profiles.

---

## 🐳 Thematic Glossary

| Term           | Meaning                             |
| -------------- | ----------------------------------- |
| Trench         | Liquidity pool                      |
| Diver          | STX staker                          |
| Dive           | Deposit STX                         |
| Pearl Shares   | Stake shares                        |
| Surface        | Withdraw STX                        |
| Treasure       | Yield/reward                        |
| Tidal Cycle    | Lock-in period (measured in blocks) |
| Ocean Guardian | Admin address                       |
| Coral Reef     | Reference hash (metadata/proof)     |

---
