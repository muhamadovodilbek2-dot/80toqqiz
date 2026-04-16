// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721Enumerable.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title RealEstate
 * @dev Professional Real Estate Blockchain Platform Contract
 * Allows registration, verification, and transfer of property assets.
 */
contract RealEstate is ERC721, ERC721Enumerable, ERC721URIStorage, Ownable, ReentrancyGuard {
    uint256 private _nextTokenId;

    struct Property {
        uint256 id;
        string location;
        uint256 price;
        string documentCID; // IPFS CID for documents
        bool isForSale;
        address creator;
        uint256 registrationDate;
    }

    // Mapping from tokenId to Property details
    mapping(uint256 => Property) private _properties;
    
    // Ownership history: tokenId => list of previous owners
    mapping(uint256 => address[]) private _ownershipHistory;

    // Access control for sensitive documents: tokenId => allowed viewer => boolean
    mapping(uint256 => mapping(address => bool)) private _documentAccess;

    event PropertyRegistered(uint256 indexed tokenId, address indexed owner, string location);
    event PropertySold(uint256 indexed tokenId, address indexed oldOwner, address indexed newOwner, uint256 price);
    event AccessGranted(uint256 indexed tokenId, address indexed viewer);
    event PriceUpdated(uint256 indexed tokenId, uint256 newPrice);

    constructor(address initialOwner) ERC721("EstateChain", "ESTATE") Ownable(initialOwner) {}

    /**
     * @dev Register a new property on the blockchain.
     * @param to The address of the property owner.
     * @param location The physical location or description of the property.
     * @param price The listing price in wei.
     * @param uri The metadata URI (JSON with images/details).
     * @param docCID The IPFS CID of the legal documents.
     */
    function registerProperty(
        address to,
        string memory location,
        uint256 price,
        string memory uri,
        string memory docCID
    ) public onlyOwner returns (uint256) {
        uint256 tokenId = _nextTokenId++;
        _safeMint(to, tokenId);
        _setTokenURI(tokenId, uri);

        _properties[tokenId] = Property({
            id: tokenId,
            location: location,
            price: price,
            documentCID: docCID,
            isForSale: true,
            creator: to,
            registrationDate: block.timestamp
        });

        _ownershipHistory[tokenId].push(to);
        _documentAccess[tokenId][to] = true;

        emit PropertyRegistered(tokenId, to, location);
        return tokenId;
    }

    /**
     * @dev Buy a property.
     */
    function buyProperty(uint256 tokenId) public payable nonReentrant {
        Property storage prop = _properties[tokenId];
        address currentOwner = ownerOf(tokenId);

        require(prop.isForSale, "Property not for sale");
        require(msg.value >= prop.price, "Insufficient funds");
        require(msg.sender != currentOwner, "Already the owner");

        // Transfer funds to the owner
        (bool success, ) = payable(currentOwner).call{value: msg.value}("");
        require(success, "Transfer failed");

        // Transfer ownership
        _transfer(currentOwner, msg.sender, tokenId);
        
        // Update state
        prop.isForSale = false;
        _ownershipHistory[tokenId].push(msg.sender);
        _documentAccess[tokenId][msg.sender] = true;

        emit PropertySold(tokenId, currentOwner, msg.sender, msg.value);
    }

    /**
     * @dev Update property price.
     */
    function updatePrice(uint256 tokenId, uint256 newPrice) public {
        require(ownerOf(tokenId) == msg.sender, "Not the owner");
        _properties[tokenId].price = newPrice;
        emit PriceUpdated(tokenId, newPrice);
    }

    /**
     * @dev Toggle for sale status.
     */
    function setForSale(uint256 tokenId, bool status) public {
        require(ownerOf(tokenId) == msg.sender, "Not the owner");
        _properties[tokenId].isForSale = status;
    }

    /**
     * @dev Grant access to private documentation.
     */
    function grantDocumentAccess(uint256 tokenId, address viewer) public {
        require(ownerOf(tokenId) == msg.sender, "Not the owner");
        _documentAccess[tokenId][viewer] = true;
        emit AccessGranted(tokenId, viewer);
    }

    /**
     * @dev Get property details.
     */
    function getProperty(uint256 tokenId) public view returns (Property memory) {
        return _properties[tokenId];
    }

    /**
     * @dev Get document CID if authorized.
     */
    function getDocumentCID(uint256 tokenId) public view returns (string memory) {
        require(_documentAccess[tokenId][msg.sender] || ownerOf(tokenId) == msg.sender, "No access to documents");
        return _properties[tokenId].documentCID;
    }

    /**
     * @dev Get full ownership history.
     */
    function getOwnershipHistory(uint256 tokenId) public view returns (address[] memory) {
        return _ownershipHistory[tokenId];
    }

    // Overrides required by Solidity

    function _update(address to, uint256 tokenId, address auth)
        internal
        override(ERC721, ERC721Enumerable)
        returns (address)
    {
        return super._update(to, tokenId, auth);
    }

    function _increaseBalance(address account, uint128 value)
        internal
        override(ERC721, ERC721Enumerable)
    {
        super._increaseBalance(account, value);
    }

    function tokenURI(uint256 tokenId)
        public
        view
        override(ERC721, ERC721URIStorage)
        returns (string memory)
    {
        return super.tokenURI(tokenId);
    }

    function supportsInterface(bytes4 interfaceId)
        public
        view
        override(ERC721, ERC721Enumerable, ERC721URIStorage)
        returns (bool)
    {
        return super.supportsInterface(interfaceId);
    }
}
