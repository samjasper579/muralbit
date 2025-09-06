# Muralbit - Public Art Registry NFTs

🎨 **Claim and showcase public art through blockchain-verified NFT ownership**

## Overview

Muralbit is a revolutionary public art registry system built on the Stacks blockchain that enables artists, communities, and art enthusiasts to claim, verify, and showcase public art installations through NFT ownership. By tokenizing public art, we create a decentralized registry that preserves cultural heritage while enabling digital ownership and community engagement.

## Features

### 🖼️ Art Registry NFT System
- **Unique Art Tokens**: Each public art piece becomes a verifiable NFT
- **Location-Based Claims**: GPS coordinates verify authentic art location
- **Artist Verification**: Built-in system for artist identity verification
- **Community Validation**: Peer verification of art authenticity

### 🗺️ Geolocation & Discovery
- **GPS Integration**: Precise location tracking for art installations
- **Discovery Mapping**: Find and explore public art near you
- **Route Planning**: Create art walking tours and experiences
- **Proximity Claims**: Location-based claiming mechanisms

### 🎭 Cultural Heritage Preservation
- **Historical Documentation**: Preserve art history on-chain
- **Metadata Storage**: Rich information about artwork, artist, and context
- **Community Stories**: Attach personal experiences and cultural significance
- **Legacy Protection**: Immutable record of public art evolution

### 💰 Creator Economy Integration
- **Artist Royalties**: Automatic payments to verified artists
- **Community Rewards**: Incentivize quality submissions and validation
- **Exhibition Rights**: License artwork for digital displays
- **Collaborative Features**: Multi-party ownership and profit sharing

## Smart Contract Architecture

The system consists of two main smart contracts:

### 1. **Art Registry (`art-registry.clar`)**
- Core NFT functionality for public art pieces
- Location-based claiming and verification
- Artist authentication and royalty management
- Community validation and governance features

### 2. **Discovery Engine (`discovery-engine.clar`)**
- Geolocation-based art discovery
- Tour creation and route management
- Reward distribution for community participation
- Analytics and engagement tracking

## Use Cases

### 🏛️ Urban Art Documentation
- Street murals and graffiti preservation
- Sculpture and installation registry
- Public monument cataloging
- Community art project tracking

### 🎨 Artist Empowerment
- Digital ownership of physical installations
- Royalty collection from NFT trades
- Portfolio building and verification
- Community recognition and awards

### 🏘️ Community Engagement
- Neighborhood art discovery
- Cultural tour creation
- Local history preservation
- Public art advocacy

### 🏢 Municipal Integration
- City-sponsored art program management
- Tourism promotion and marketing
- Cultural district development
- Public art maintenance tracking

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm
- Git
- Stacks Wallet for testing

### Installation
```bash
# Clone the repository
git clone https://github.com/samjasper579/muralbit.git
cd muralbit

# Install dependencies
npm install

# Run tests
npm test

# Check contracts
clarinet check
```

### Deployment
```bash
# Deploy to testnet
clarinet publish --testnet

# Deploy to mainnet
clarinet publish --mainnet
```

## Contract Interaction

### Claiming an Art Piece
```clarity
;; Claim a public art NFT with location verification
(contract-call? .art-registry claim-artwork 
  u1                           ;; artwork-id
  { latitude: 40.7589, longitude: -73.9851 }  ;; GPS coordinates
  u"Subway Mosaic"             ;; artwork-title
  u"Historic subway tile art"  ;; description
  'SP123...ABC)                ;; artist (optional)
```

### Discovering Nearby Art
```clarity
;; Find art within a radius
(contract-call? .discovery-engine find-nearby-art
  { latitude: 40.7589, longitude: -73.9851 }  ;; current location
  u1000)                       ;; radius in meters
```

### Creating Art Tours
```clarity
;; Create a curated art tour
(contract-call? .discovery-engine create-tour
  u"Downtown Street Art Tour"  ;; tour name
  (list u1 u2 u3 u4)          ;; artwork IDs in sequence
  u"Explore the vibrant street art scene")  ;; description
```

## API Reference

### Public Functions
- `claim-artwork`: Submit new public art for NFT creation
- `verify-location`: Validate GPS coordinates for authenticity
- `transfer-artwork`: Transfer NFT ownership (with restrictions)
- `add-community-vote`: Vote on artwork authenticity
- `create-tour`: Build curated art experiences
- `join-tour`: Participate in community tours

### Read-Only Functions
- `get-artwork-info`: Retrieve complete artwork metadata
- `get-nearby-artworks`: Find art within geographic bounds
- `get-artist-portfolio`: View all works by verified artist
- `get-community-stats`: Access engagement metrics
- `verify-ownership`: Check current NFT ownership
- `get-tour-details`: Access tour information and routes

## Tokenomics

### NFT Mechanics
- **Unique Tokens**: Each artwork generates one NFT
- **Location Binding**: NFTs tied to specific GPS coordinates
- **Community Validation**: Peer verification required for authenticity
- **Transfer Restrictions**: Limited transferability to prevent speculation

### Reward System
- **Claim Rewards**: Tokens for successful art submissions
- **Validation Rewards**: Incentives for community verification
- **Discovery Bonuses**: Rewards for finding unclaimed art
- **Tour Participation**: Tokens for completing art tours

## Security Considerations

- **Location Verification**: GPS coordinate validation prevents fake claims
- **Artist Authentication**: Identity verification for creator rights
- **Community Moderation**: Decentralized content validation
- **Spam Prevention**: Rate limiting and quality controls
- **Privacy Protection**: Optional anonymity for community members

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Implement your changes with tests
4. Commit your changes (`git commit -m 'Add amazing feature'`)
5. Push to the branch (`git push origin feature/amazing-feature`)
6. Open a Pull Request

## Testing

```bash
# Run all tests
npm test

# Run specific test file
npx vitest tests/art-registry.test.ts

# Check contract syntax
clarinet check

# Integration tests
npm run test:integration
```

## Roadmap

- [ ] Mobile app with camera integration
- [ ] Augmented reality features
- [ ] Integration with city tourism boards
- [ ] Multi-chain support (Bitcoin L2)
- [ ] Advanced analytics dashboard
- [ ] Social features and artist profiles

## Community

- **Discord**: Join our art community discussions
- **Twitter**: @MuralbitNFT for updates
- **GitHub**: Report issues and contribute
- **Email**: hello@muralbit.art

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Support

For support and questions:
- Create an issue on GitHub
- Join our Discord community
- Email: support@muralbit.art

---

**Built with ❤️ for artists and art lovers worldwide on Stacks blockchain**

### Sample Public Art Categories

- **Street Murals**: Colorful wall paintings and community art
- **Sculptures**: Three-dimensional public installations
- **Mosaics**: Tile and glass artistic compositions
- **Monuments**: Historical and commemorative structures
- **Interactive Installations**: Touch-responsive and digital art
- **Graffiti**: Urban expression and street culture
- **Community Gardens**: Collaborative artistic landscaping
- **Temporary Exhibitions**: Pop-up and rotating art displays
