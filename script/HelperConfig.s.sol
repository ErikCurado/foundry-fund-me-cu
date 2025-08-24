//SPDX-Licensed-Identified: MIT

// 1. Deploy mocks when we are on a local network. Don't deploy mocks when we are on a testnet or mainnet
// 2. Keep track of contract addresses accross different chains
// Sepolia ETH/USD Address
// Mainnet ETH/USD Address

pragma solidity ^0.8.18;

import {Script} from "forge-std/Script.sol";
import {MockV3Aggregator} from "../test/mocks/MockV3Aggregator.sol";

contract HelperConfig is Script {
    NetworkConfig public activeNetworkConfig;

    uint8 public constant DECIMALS = 18;
    int256 public constant INITIAL_ANSWER_PRICE = 2000e8; // 2000 USD in 18 decimals

    struct NetworkConfig {
        address priceFeed; // Eth/USD price feed address
    }

    constructor() {
        if (block.chainid == 11155111) {
            activeNetworkConfig = getSepoliaEthConfig();
        } else if (block.chainid == 1) {
            activeNetworkConfig = getMainnetEthConfig();
        } else {
            activeNetworkConfig = getOrCreateAnvilEthConfig();
        }
    }

    function getSepoliaEthConfig() public pure returns (NetworkConfig memory) {
        // Price feed address
        NetworkConfig memory sepoliaConfig = NetworkConfig({
            priceFeed: 0x694AA1769357215DE4FAC081bf1f309aDC325306
        });
        // vrf address
        // gas price
        return sepoliaConfig;
    }

    function getMainnetEthConfig() public pure returns (NetworkConfig memory) {
        // price feed address
        NetworkConfig memory ethConfig = NetworkConfig({
            priceFeed: 0x5f4eC3Df9cbd43714FE2740f5E3616155c5b8419
        });
        return ethConfig;
    }

    function getOrCreateAnvilEthConfig() public returns (NetworkConfig memory) {
        if (activeNetworkConfig.priceFeed != address(0)) {
            return activeNetworkConfig; // if the price feed is already set, return it
        }
        //If we call anvilConfig() without if statement above we will create a new price feed every time we call it, if it is not address(0) go on and create a new price feed
        // Price feed address.
        //1.Deploy the mock price feed (we need to deploy our own mock price feed that´s why we got folder test/mocks/MockV3Aggregator.sol)
        //2.Return the mock price feed address

        vm.startBroadcast();
        MockV3Aggregator mockPriceFeed = new MockV3Aggregator(
            DECIMALS,
            INITIAL_ANSWER_PRICE
        ); // (2000 USD in 18 decimals) following the constuctor of MockV3Aggregator decimmals and initial answer
        vm.stopBroadcast();

        NetworkConfig memory anvilConfig = NetworkConfig({
            priceFeed: address(mockPriceFeed)
        });
        return anvilConfig;
    }
}
