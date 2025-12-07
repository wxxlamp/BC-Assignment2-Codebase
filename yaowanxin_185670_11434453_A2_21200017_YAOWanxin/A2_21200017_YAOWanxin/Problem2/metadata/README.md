# Creator Metadata Examples

This directory contains example metadata files for the Influencer Reputation Platform NFT system.

## Files

- **example-gaming-creator.json**: Sample metadata for a gaming content creator
- **example-art-creator.json**: Sample metadata for an art/design creator
- **example-tech-creator.json**: Sample metadata for a technology reviewer

## Quick Start

1. Choose an example file that matches your creator category
2. Customize the fields (name, description, attributes)
3. Upload your creator avatar image to IPFS
4. Update the `image` field with your actual IPFS CID
5. Upload the metadata JSON to IPFS
6. Use the metadata CID when calling `registerCreator()`

## Metadata Schema

All metadata files follow the ERC-721 metadata standard:

```json
{
  "name": "Creator Name",
  "description": "Creator bio and description",
  "image": "ipfs://QmHash...",
  "attributes": [
    {
      "trait_type": "Attribute Name",
      "value": "Attribute Value"
    }
  ]
}
```

## Usage Example

```solidity
// After uploading metadata to IPFS
string memory metadataURI = "ipfs://QmYourActualMetadataCID";

// Register creator with metadata
influencerNFT.registerCreator(metadataURI);

// The contract will:
// 1. Mint a unique NFT for the creator
// 2. Store the metadata URI
// 3. Query initial tier from ReputationManager
// 4. Emit CreatorRegistered and TierAnnounced events
```

## Customization Tips

### Name
- Keep it concise and memorable
- Should match your brand identity

### Description
- 1-2 sentences describing your content and audience
- Highlight your unique value proposition

### Image
- Recommended size: 500x500px or 1000x1000px
- Supported formats: PNG, JPG, GIF
- Keep file size under 1MB for faster loading

### Attributes
Common attribute types:
- **Category**: Gaming, Art, Music, Technology, Education, etc.
- **Platform**: YouTube, Twitch, Instagram, TikTok, etc.
- **Content Type**: Streams, Tutorials, Reviews, Entertainment, etc.
- **Specialization**: Your specific niche or expertise


