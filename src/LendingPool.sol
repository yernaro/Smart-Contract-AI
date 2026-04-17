// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "openzeppelin-contracts/contracts/token/ERC20/IERC20.sol";

contract LendingPool {
    IERC20 public collateralToken;
    IERC20 public debtToken;

    uint256 public constant LTV = 75;
    uint256 public constant LIQ_THRESHOLD = 100;

    mapping(address => uint256) public deposited;
    mapping(address => uint256) public borrowed;
    mapping(address => uint256) public lastBorrowTime;

    event Deposited(address user, uint256 amount);
    event Borrowed(address user, uint256 amount);
    event Repaid(address user, uint256 amount);
    event Withdrawn(address user, uint256 amount);
    event Liquidated(address user, address liquidator);

    constructor(address _collateral, address _debt) {
        collateralToken = IERC20(_collateral);
        debtToken = IERC20(_debt);
    }

    function deposit(uint256 amount) external {
        require(amount > 0, "zero");
        collateralToken.transferFrom(msg.sender, address(this), amount);
        deposited[msg.sender] += amount;
        emit Deposited(msg.sender, amount);
    }

    function maxBorrow(address user) public view returns (uint256) {
        return (deposited[user] * LTV) / 100;
    }

    function debtWithInterest(address user) public view returns (uint256) {
        uint256 debt = borrowed[user];
        if (debt == 0) return 0;

        uint256 timePassed = block.timestamp - lastBorrowTime[user];

        uint256 interest = (debt * timePassed) / 365 days / 10;

        return debt + interest;
    }

    function borrow(uint256 amount) external {
        require(amount > 0, "zero");

        uint256 newDebt = debtWithInterest(msg.sender) + amount;

        require(newDebt <= maxBorrow(msg.sender), "ltv exceeded");

        borrowed[msg.sender] = newDebt;
        lastBorrowTime[msg.sender] = block.timestamp;

        debtToken.transfer(msg.sender, amount);

        emit Borrowed(msg.sender, amount);
    }

    function repay(uint256 amount) external {
        require(amount > 0, "zero");

        uint256 debt = debtWithInterest(msg.sender);

        if (amount > debt) amount = debt;

        debtToken.transferFrom(msg.sender, address(this), amount);

        borrowed[msg.sender] = debt - amount;
        lastBorrowTime[msg.sender] = block.timestamp;

        emit Repaid(msg.sender, amount);
    }

    function healthFactor(address user) public view returns (uint256) {
        uint256 debt = debtWithInterest(user);

        if (debt == 0) return type(uint256).max;

        return (deposited[user] * 100) / debt;
    }

    function withdraw(uint256 amount) external {
        require(amount > 0, "zero");
        require(amount <= deposited[msg.sender], "too much");

        deposited[msg.sender] -= amount;

        require(healthFactor(msg.sender) > LIQ_THRESHOLD, "unsafe");

        collateralToken.transfer(msg.sender, amount);

        emit Withdrawn(msg.sender, amount);
    }

    function liquidate(address user) external {
        require(healthFactor(user) <= LIQ_THRESHOLD, "healthy");

        uint256 collateral = deposited[user];
        uint256 debt = debtWithInterest(user);

        debtToken.transferFrom(msg.sender, address(this), debt);
        collateralToken.transfer(msg.sender, collateral);

        deposited[user] = 0;
        borrowed[user] = 0;
        lastBorrowTime[user] = 0;

        emit Liquidated(user, msg.sender);
    }
}