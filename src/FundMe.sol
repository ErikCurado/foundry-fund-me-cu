// SPDX-License-Identifier: MIT
pragma solidity >=0.8.0 <0.9.0;

// Get funds from users
// Withdraw funds
// Set a minimum value in USD

import {AggregatorV3Interface} from "@chainlink/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";
import {PriceConverter} from "./PriceConverter.sol";

error FundMe__NotOwner();

contract FundMe {
    using PriceConverter for uint256;

    //State Variables!
    mapping(address funder => uint256 amountFunded)
        private s_addressToAmountFunded;
    address[] private s_funders;
    // Could we make this constant?  /* hint: no! We need to know who the owner is. */
    //address public /* immutable */ i_owner; //immutable can be set once and we cant change it afterwards
    address private immutable i_owner; //private var because we need to get owner in the test script
    uint256 public constant MINIMUM_USD = 5e18; // store in wei for USD equivalent another variaty: 5e18
    AggregatorV3Interface private s_priceFeed;

    constructor(address priceFeed) {
        i_owner = msg.sender;
        s_priceFeed = AggregatorV3Interface(priceFeed);
    }

    function fund() public payable {
        //require(msg.sender == owner, "Must be sender!");
        require(
            msg.value.getConversionRate(s_priceFeed) >= MINIMUM_USD,
            "Did not send enough ETH!"
        );

        //addressToAmountFunded[msg.sender] = addressToAmountFunded[msg.sender] + msg.value;
        s_addressToAmountFunded[msg.sender] += msg.value; // as an alternative to the code above
        s_funders.push(msg.sender);
    }

    function getVersion() public view returns (uint256) {
        AggregatorV3Interface priceFeed = AggregatorV3Interface(s_priceFeed);
        return priceFeed.version();
    }

    function cheaperWithdraw() public onlyOwner {
        uint256 fundersLength = s_funders.length; //fundersLength is now a memory var instead of reading from storage every time in the loop
        for (
            uint256 funderIndex = 0;
            funderIndex < fundersLength;
            funderIndex += 1
        ) {
            address funder = s_funders[funderIndex];
            s_addressToAmountFunded[funder] = 0;
        }
        s_funders = new address[](0); /*reset the funder´s array to 0*/
    }

    function withdraw() public onlyOwner {
        //for loop
        //[1, 2, 3, 4]  elements
        //0, 1, 2, 3    indexes
        //for (starting index, ending index, step amount)
        for (
            uint256 funderIndex = 0;
            funderIndex < s_funders.length;
            funderIndex += 1 //alternative to funderIndex++ both means funderIndex + 1
        ) {
            address funder = s_funders[funderIndex];
            s_addressToAmountFunded[funder] = 0;
        }

        s_funders = new address[](0); /*reset the funder´s array to 0*/

        /* Actually withdraw the funds there are three ways transfer, send and call  */
        /* msg.sender = address
         *  payable(msg.sender) = payable address, but there is some issues with this.
         *
         * ~~~~~~~~~~ How to send Ether?
         *   You can send Ether to other contracts by
         *   transfer (2300 gas, throws error)
         *   send (2300 gas, returns bool)
         *   call (forward all gas or set gas, returns bool)
         */

        //payable(msg.sender).transfer(address(this).balance); // it throws error if transfer fails and automatically reverts.

        //bool sendSucess = payable(msg.sender).send(address(this).balance); // it returns a bool if it fails, so accounting with this we´ve add require statment if it fails it will revert
        //require(sendSucess, "Send failed!");

        (bool callSuccess /*bytes memory dataReturned*/, ) = payable(msg.sender)
            .call{value: address(this).balance}(""); //recommended way to send or receive eth or any other native blockchain token
        require(callSuccess, "Call failed!");
    }

    /*modifier onlyOwner(){
        require(msg.sender == i_owner, "Must be owner!");
        _;
    }*/

    modifier onlyOwner() {
        if (msg.sender != i_owner) {
            revert FundMe__NotOwner();
        }
        _;
    }

    receive() external payable {
        fund();
    }

    fallback() external payable {
        fund();
    }

    /**
     * View / Pure functions (Getters)
     */
    function getAddressToAmountFunded(
        address fundingAddress
    ) external view returns (uint256) {
        return s_addressToAmountFunded[fundingAddress];
    }

    function getFunder(uint256 index) external view returns (address) {
        return s_funders[index];
    }

    function getOwner() external view returns (address) {
        return i_owner;
    }
}
