// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Script, console} from "forge-std/Script.sol";
import {HelperConfig, CodeConstants} from "./HelperConfig.s.sol";
import {VRFCoordinatorV2_5Mock} from "@chainlink/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";
import {LinkToken} from "../test/mocks/LinkToken.sol";
import {DevOpsTools} from "lib/foundry-devops/src/DevOpsTools.sol";

contract CreateSubscription is Script, CodeConstants {
    function createSubscriptionUsingConfig() public returns (uint256, address) {
        HelperConfig helperConfig = new HelperConfig();
        address vrfCoordinator = address(helperConfig.getConfig().vrfCoordinator);
        address account = helperConfig.getConfig().account;
        (uint256 subId, address coordinator) = createSubscription(vrfCoordinator, account);
        return (subId, coordinator);
    }

    function createSubscription(address vrfCoordinator, address account) public returns (uint256, address) {
        // Create subscription
        console.log("Creating subscription on chain Id: ", block.chainid);
        vm.startBroadcast();
        uint256 subId = VRFCoordinatorV2_5Mock(vrfCoordinator).createSubscription();
        vm.stopBroadcast();
        console.log("Subscription created with ID: ", subId);
        console.log("Please update the HelperConfig.s.sol file with this subscription ID");

        return (subId, vrfCoordinator);
    }

    function run() external {
        vm.startBroadcast();
        // Deploy Raffle contract here with necessary constructor arguments
        vm.stopBroadcast();
    }
}

contract FundSubscription is Script, CodeConstants {
    uint256 public constant FUND_AMOUNT = 3 ether; // 3 LINK

    function fundScriptionUsingConfig() public {
        HelperConfig helperConfig = new HelperConfig();
        address vrfCoordinator = helperConfig.getConfig().vrfCoordinator;
        uint256 subscriptionId = helperConfig.getConfig().subscriptionId;
        address linkToken = helperConfig.getConfig().link;
        address account = helperConfig.getConfig().account;
        fundSubscription(vrfCoordinator, linkToken, subscriptionId, account);
    }

    function fundSubscription(address vrfCoordinator, address linkToken, uint256 subscriptionId, address account)
        public
    {
        console.log("Funding subscription on chain Id: ", block.chainid);
        vm.startBroadcast();
        // Fund subscription
        VRFCoordinatorV2_5Mock(vrfCoordinator).fundSubscription(subscriptionId, FUND_AMOUNT);
        vm.stopBroadcast();
        console.log("Subscription funded with ", FUND_AMOUNT, " wei");
        if (block.chainid == LOCAL_CHAIN_ID) {
            vm.startBroadcast();
            VRFCoordinatorV2_5Mock(vrfCoordinator).fundSubscription(subscriptionId, FUND_AMOUNT * 100);
            vm.stopBroadcast();
        } else {
            vm.startBroadcast(account);
            LinkToken(linkToken).transferAndCall(vrfCoordinator, FUND_AMOUNT, abi.encode(subscriptionId));
            vm.stopBroadcast();
        }
    }

    function run() public {
        fundScriptionUsingConfig();
    }
}

contract AddConsumer is Script, CodeConstants {
    function addConsumerUsingConfig(address raffleAddress) public {
        HelperConfig helperConfig = new HelperConfig();
        address vrfCoordinator = helperConfig.getConfig().vrfCoordinator;
        uint256 subscriptionId = helperConfig.getConfig().subscriptionId;
        address account = helperConfig.getConfig().account;
        addConsumer(raffleAddress, vrfCoordinator, subscriptionId, account);
    }

    function addConsumer(address contractToAddVrf, address vrfCoordinator, uint256 subscriptionId, address account) public {
        console.log("Adding consumer to VRF Coordinator: ", contractToAddVrf);
        console.log("To vrfCoordinator : ", vrfCoordinator);
        console.log("On chain Id: ", block.chainid);
        vm.startBroadcast(account);
        VRFCoordinatorV2_5Mock(vrfCoordinator).addConsumer(subscriptionId, contractToAddVrf);
        vm.stopBroadcast();
        console.log("Consumer added: ", contractToAddVrf);
    }

    function run() external {
        address mostRecentlyDeployed = DevOpsTools.get_most_recent_deployment("Raffle", block.chainid);
        addConsumerUsingConfig(mostRecentlyDeployed);
    }
}
