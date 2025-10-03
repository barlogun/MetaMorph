# 🌀 MetaMorph Protocol

**MetaMorph** is a trustless interoperability protocol for gaming NFTs built on **Stacks**, secured by **Bitcoin**. It enables **cross-game NFT transformation**, asset trait/capability management, and royalty-enforced creator economics—making interoperable, dynamic game assets a reality.

> Powered by Stacks Layer 2 and Bitcoin finality, MetaMorph ensures digital asset provenance and programmable utility across gaming metaverses.

---

## 🧩 System Overview

MetaMorph introduces a structured Layer 2 protocol for **registering games**, **minting and tracking NFTs**, and **defining rules** for NFT interoperability across games. NFTs can have dynamic traits and capabilities and transform their appearance or metadata depending on the game context they are loaded into.

Core concepts:

* **Game Registration** – Verified developers register games to participate in the ecosystem.
* **NFT Asset Registry** – Tracks NFT origin, creator, royalty data, and metadata URL.
* **Trait & Capability Systems** – Dynamic metadata models that allow for reusability and flexible representation across different environments.
* **Cross-Game Conversion Rules** – Define how an NFT should transform when transferred to another game.

---

## 🧱 Contract Architecture

The smart contract is implemented in **Clarity**, the safe and decidable smart contract language for Stacks. The architecture is modular and permission-aware, offering fine-grained control over asset transformation and developer roles.

### 🎮 Game Registry

* Each game is uniquely identified by a `game-id`.
* Developers must register their games before registering assets.
* Games are tied to developer principals for verification and authorization.

### 🎨 NFT Asset Registry

* NFTs are identified by a `nft-id` and are linked to the game they originated from.
* The NFT metadata includes:

  * Creator address
  * Metadata URI
  * Royalty percentage (in basis points)
  * Creation block
  * Activation status

### 🧬 Trait System

* **Trait Categories** define reusable classification buckets (e.g., "Element Type", "Rarity").
* **NFT Traits** map an NFT to a value within a trait category (e.g., NFT#1 → "Rarity": "Legendary").

### ⚙️ Capability System

* **Capabilities** define potential functions or behaviors of an NFT (e.g., "Can-Fly", "Attack-Power").
* NFTs can have capabilities with additional JSON-encoded configuration metadata.

### 🔁 Cross-Game Conversion Rules

* Define how an NFT transforms when moved between games.
* Rules include a `display-name`, `asset-url`, and JSON-based `properties`.
* Each rule is scoped by the originating game, target game, and NFT.

---

## 🔐 Authorization Model

| Operation                   | Allowed Roles                          |
| --------------------------- | -------------------------------------- |
| Register game               | Any principal                          |
| Register NFT                | Game developer or protocol admin       |
| Set trait / capability      | NFT creator or protocol admin          |
| Define conversion rule      | NFT creator, target game dev, or admin |
| Delete conversion rule      | NFT creator, target game dev, or admin |
| Register trait/capability   | Protocol admin only                    |
| Transfer protocol ownership | Protocol admin only                    |

---

## 🔁 Data Flow

### NFT Lifecycle Flow (Registration → Cross-Game Use)

```mermaid
sequenceDiagram
    participant D as Developer
    participant C as Contract
    participant U as User
    D->>C: register-game(game-id, metadata)
    D->>C: register-nft(nft-id, origin-game-id, metadata-url)
    D->>C: set-nft-trait(nft-id, category-id, value)
    D->>C: set-nft-capability(nft-id, capability-id, enabled, props)
    D->>C: create-conversion-rule(nft-id, target-game-id, asset-url, props)
    U->>C: is-nft-compatible-with-game(nft-id, target-game-id)
    C-->>U: true / false (based on rule existence)
```

---

## 📦 Key Data Maps

| Map Name                | Purpose                                   |
| ----------------------- | ----------------------------------------- |
| `games`                 | Stores game metadata                      |
| `nfts`                  | Stores NFT core metadata                  |
| `trait-categories`      | Registered trait categories               |
| `nft-traits`            | NFT → Trait Category → Value mapping      |
| `capabilities`          | Capability definitions                    |
| `nft-capabilities`      | NFT → Capability mapping                  |
| `conversion-rules`      | NFT transformation rules across games     |
| `game-ids-by-developer` | Reverse lookup for dev → registered games |

---

## ✅ Use Cases

* 🗡 **Shared Game Items:** Sword NFTs usable across medieval and sci-fi RPGs.
* 🧑‍🎨 **Skins that Transform:** Character skins that adapt appearance and resolution based on the game engine.
* 🏆 **Cross-Ecosystem Achievements:** Trophies visible in all partner games.
* 🧱 **Composable Assets:** Combine traits + capabilities for customizable digital personas.

---

## 📜 Developer Checklist

Before using MetaMorph:

1. ✅ Register your game with `register-game`.
2. 🎨 Define asset types using `register-nft`.
3. 🧬 Register reusable trait or capability definitions (admin).
4. 🛠 Assign traits and capabilities to NFTs.
5. 🔁 Create transformation rules for target games.

---

## 📄 License

MIT License
