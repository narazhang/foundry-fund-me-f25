// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {Test, console} from "forge-std/Test.sol";
import {FundMe} from "../../src/FundMe.sol";
import {DeployFundMe} from "../../script/DeployFundMe.s.sol";

contract FundMeTes is Test {
    FundMe fundMe;

    address user = makeAddr("user");

    uint256 constant SEND_VALUE = 0.1 ether;

    uint256 public constant STARTING_USER_BALANCE = 10 ether;

    uint160 public constant USER_NUMBER = 50;

    //部署合约
    function setUp() external {
        //fundMe = new FundMe(0x694AA1769357215DE4FAC081bf1f309aDC325306);
        DeployFundMe deployFundMe = new DeployFundMe();

        //vm是 Foundry 的虚拟机器对象，提供作弊码功能
        vm.deal(user, STARTING_USER_BALANCE); // 为 user 分配 10 ETH

        fundMe = deployFundMe.run();
    }

    function testMinimumDollarIsFive() public view {
        assertEq(fundMe.MINIMUM_USD(), 5e18);
    }

    function testOwnerIsMsgSender() public view {
        console.log("fuck the world!");

        assertEq(fundMe.getOwner(), msg.sender);
    }

    function testPriceFeedVersionISAccurate() public view {
        uint256 version = fundMe.getVersion();
        assertEq(version, 4); // Assuming the version is 4, change it if necessary
    }

    //发送的ETH余额不够  交易回滚 返回pass 测试通过
    function testFundFailsWithoutEnoughETH() public {
        vm.expectRevert();
        fundMe.fund();
    }

    function testFundUpdatesFundedDataStructure() public {
        // fundMe.fund{value: 10e18}();

        // // 调用fundMe.getAddressToAmountFunded 查出里面的资助金额
        // uint amountFunded = fundMe.getAddressToAmountFunded(address(this));
        // assertEq(amountFunded, 10e18);

        // 模拟一个用户地址
        vm.prank(user); // 模拟 user 调用

        //向合约发送SEND_VALUE = 0.1 ether
        fundMe.fund{value: SEND_VALUE}();

        //获取发送后账户余额

        uint256 amountFunded = fundMe.getAddressToAmountFunded(user);

        assertEq(amountFunded, SEND_VALUE); // 测试通过

        // address user = address(123); // 模拟一个用户地址
        // vm.deal(user, 10 ether); // 为 user 分配 10 ETH
        // vm.prank(user); // 模拟 user 调用
        // fundMe.fund{value: 10e18}(); // 发送 10 ETH
        // uint256 amountFunded = fundMe.getAddressToAmountFunded(user);
        // assertEq(amountFunded, 10e18); // 验证资助金额
    }

    function testAddsFunderToArrayOfFunders() public {
        //prank可以将msg,sender设置为指定的地址 用于下一子调用
        vm.prank(user);

        fundMe.fund{value: SEND_VALUE}();

        address funder = fundMe.getFunder(0);

        assertEq(funder, user);
    }

    modifier funded() {
        vm.prank(user);
        fundMe.fund{value: SEND_VALUE}();
        _;
    }

    function testOnlyOwnerCanWithDraw() public funded {
        // vm.prank(user);
        // fundMe.fund{value: SEND_VALUE}();

        vm.prank(user);
        vm.expectRevert();
        fundMe.withdraw();
    }

    //模拟合约持有者能否进行取款
    function testWithDrawWithASingleFunder() public funded {
        // 获取合约初始余额
        uint256 startingOwnerBalance = fundMe.getOwner().balance;
        // 获取拥有者初始余额
        uint256 startingFundMeBalance = address(fundMe).balance;

        // Act: 模拟拥有者调用 withdraw
        vm.startPrank(fundMe.getOwner()); // 模拟合约拥有者调用
        fundMe.withdraw(); // 调用 withdraw 函数提取资金
        vm.stopPrank(); // 停止模拟

        // Assert: 验证结果
        uint256 endingOwnerBalance = fundMe.getOwner().balance; // 获取提取后拥有者余额
        uint256 endingFundMeBalance = address(fundMe).balance; // 获取提取后合约余额

        //withdraw后 合约余额为0
        assertEq(endingFundMeBalance, 0);

        //开始的合约余额  +  合约拥有者的余额相= 等于合约拥有者的余额
        assertEq(
            startingFundMeBalance + startingOwnerBalance,
            endingOwnerBalance
        );
    }

    function testWithdrawFromMultipleFunders() public {
        uint160 numberOfFunders = 10; // 定义 10 个投资者
        uint160 startingFunderIndex = 2 + USER_NUMBER; // 从特定地址开始，避免冲突
        uint256 originalFundMeBalance = address(fundMe).balance; // 记录初始合约余额

        // Arrange: 模拟多个用户投资
        for (
            uint160 i = startingFunderIndex;
            i < numberOfFunders + startingFunderIndex;
            i++
        ) {
            hoax(address(i), STARTING_USER_BALANCE); // 为地址分配 ETH 并模拟
            fundMe.fund{value: SEND_VALUE}(); // 每个用户投资 1 ETH
        }

        uint256 startingFundedeBalance = address(fundMe).balance; // 投资后合约余额
        uint256 startingOwnerBalance = fundMe.getOwner().balance; // 投资后拥有者余额

        // Act: 模拟拥有者调用 withdraw
        vm.startPrank(fundMe.getOwner());
        fundMe.withdraw();
        vm.stopPrank();

        // Assert: 验证结果
        assert(address(fundMe).balance == 0); // 验证合约余额为 0
        assert(
            startingFundedeBalance + startingOwnerBalance ==
                fundMe.getOwner().balance
        ); // 验证资金转移

        uint256 expectedTotalValueWithdrawn = (numberOfFunders * SEND_VALUE) +
            originalFundMeBalance; // 预期提取总额
        uint256 totalValueWithdrawn = fundMe.getOwner().balance -
            startingOwnerBalance; // 实际提取总额
        assert(expectedTotalValueWithdrawn == totalValueWithdrawn); // 验证提取金额正确
    }
}
