// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {Test, console} from "forge-std/Test.sol";
import {FundMe} from "../../src/FundMe.sol";
import {DeployFundMe} from "../../script/DeployFundMe.s.sol";
import {FundFundMe,WithdrawFundMe} from "../../script/Interactions.s.sol";

contract IntegrationsTest is Test {
    FundMe fundMe;
    address user = makeAddr("user");

    uint256 constant SEND_VALUE = 0.1 ether;

    uint256 public constant STARTING_USER_BALANCE = 10 ether;

    uint160 public constant USER_NUMBER = 50;

    function setUp() external {
        DeployFundMe deployFundMe = new DeployFundMe();

        fundMe = deployFundMe.run();

        //vm是 Foundry 的虚拟机器对象，提供作弊码功能
        vm.deal(user, STARTING_USER_BALANCE); // 为 user 分配 10 ETH
    }

    function testUserCanFundIntegrations() public {
        FundFundMe fundFundMe = new FundFundMe();
        fundFundMe.fundFundMe(address(fundMe));
        
        WithdrawFundMe withdrawFundMe = new WithdrawFundMe();
        withdrawFundMe.withdrawFundMe(address(fundMe));

        assert(address(fundMe).balance == 0);
    }
}
