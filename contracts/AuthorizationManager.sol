// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import "@openzeppelin/contracts/utils/cryptography/MessageHashUtils.sol";


contract AuthorizationManager {
    using ECDSA for bytes32;
    using MessageHashUtils for bytes32;

    // signer who creates off-chain authorizations
    address public signer;

    // init protection
    bool private initialized;

    // authId => consumed
    mapping(bytes32 => bool) public consumed;

    event Initialized(address signer);
    event AuthorizationConsumed(bytes32 indexed authId, address indexed recipient, uint256 amount);

    error NotInitialized();
    error AlreadyInitialized();
    error InvalidSigner();
    error AuthorizationAlreadyUsed();
    error InvalidSignature();

    /// @notice one-time initialization (docker deploy will call this)
    function initialize(address signer_) external {
        if (initialized) revert AlreadyInitialized();
        if (signer_ == address(0)) revert InvalidSigner();

        signer = signer_;
        initialized = true;

        emit Initialized(signer_);
    }

    function isInitialized() external view returns (bool) {
        return initialized;
    }

    /// @dev message format bound to vault + chain + recipient + amount + nonce
    function getAuthId(
        address vault,
        uint256 chainId,
        address recipient,
        uint256 amount,
        uint256 nonce
    ) public pure returns (bytes32) {
        return keccak256(abi.encodePacked(vault, chainId, recipient, amount, nonce));
    }

    /// @notice called ONLY by vault. verifies signature and consumes auth.
    function verifyAuthorization(
        address vault,
        address recipient,
        uint256 amount,
        uint256 nonce,
        bytes calldata signature
    ) external returns (bool) {
        if (!initialized) revert NotInitialized();

        // chain binding
        uint256 chainId = block.chainid;

        bytes32 authId = getAuthId(vault, chainId, recipient, amount, nonce);

        if (consumed[authId]) revert AuthorizationAlreadyUsed();

        // verify signer
        bytes32 ethSigned = authId.toEthSignedMessageHash();
        address recovered = ethSigned.recover(signature);

        if (recovered != signer) revert InvalidSignature();

        // consume exactly once
        consumed[authId] = true;

        emit AuthorizationConsumed(authId, recipient, amount);
        return true;
    }
}
