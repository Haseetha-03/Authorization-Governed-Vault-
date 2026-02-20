// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IAuthorizationManager {
    function verifyAuthorization(
        address vault,
        address recipient,
        uint256 amount,
        uint256 nonce,
        bytes calldata signature
    ) external returns (bool);
}

contract SecureVault {
    IAuthorizationManager public authManager;

    bool private initialized;

    // internal accounting (never negative)
    uint256 public totalDeposited;
    uint256 public totalWithdrawn;

    event Initialized(address authManager);
    event Deposited(address indexed from, uint256 amount, uint256 timestamp);
    event Withdrawn(address indexed to, uint256 amount, uint256 timestamp);

    error AlreadyInitialized();
    error NotInitialized();
    error InvalidAuthManager();
    error InsufficientVaultBalance();
    error AuthorizationFailed();
    error TransferFailed();

    /// @notice one-time initialization (docker deploy will call this)
    function initialize(address authManager_) external {
        if (initialized) revert AlreadyInitialized();
        if (authManager_ == address(0)) revert InvalidAuthManager();

        authManager = IAuthorizationManager(authManager_);
        initialized = true;

        emit Initialized(authManager_);
    }

    function isInitialized() external view returns (bool) {
        return initialized;
    }

    /// @notice anyone can deposit native currency
    receive() external payable {
        if (!initialized) revert NotInitialized();

        totalDeposited += msg.value;
        emit Deposited(msg.sender, msg.value, block.timestamp);
    }

    /// @notice withdraw only if AuthorizationManager approves
    function withdraw(
        address recipient,
        uint256 amount,
        uint256 nonce,
        bytes calldata signature
    ) external {
        if (!initialized) revert NotInitialized();

        if (address(this).balance < amount) revert InsufficientVaultBalance();

        // Ask AuthorizationManager (vault does NOT verify signature)
        bool ok = authManager.verifyAuthorization(
            address(this),
            recipient,
            amount,
            nonce,
            signature
        );

        if (!ok) revert AuthorizationFailed();

        // effects first (exactly once)
        totalWithdrawn += amount;

        // interaction
        (bool sent, ) = recipient.call{value: amount}("");
        if (!sent) revert TransferFailed();

        emit Withdrawn(recipient, amount, block.timestamp);
    }
}
