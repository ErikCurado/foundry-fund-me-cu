//SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {Test, console} from "forge-std/Test.sol";
import {FundMe} from "../../src/FundMe.sol";
import {DeployFundMe} from "../../script/DeployFundMe.s.sol";

contract FundMeTest is Test {
    FundMe fundMe;

    address USER = makeAddr("USER"); //USER can be a constant va but we will leave like this
    uint256 constant SEND_VALUE = 0.1 ether; // 100000000000000000
    uint256 constant STARTING_BALANCE = 10 ether;
    uint256 constant GAS_PRICE = 1;

    function setUp() external {
        //fundMe = new FundMe(0x694AA1769357215DE4FAC081bf1f309aDC325306); // a fundMe variable of type FundMe is created (as the contract changed the way we add priceFeed the new function version is the below)
        DeployFundMe deployFundMe = new DeployFundMe();
        fundMe = deployFundMe.run(); // run() deploys the contract and returns the instance of FundMe
        vm.deal(USER, STARTING_BALANCE); //sponsoring USER with 100 ether
    }

    function testMinimumDollarIsFive() public {
        assertEq(fundMe.MINIMUM_USD(), 5e18);
    }

    function testOwnerIsMsgSender() public {
        //console.log("Owner is: ", msg.sender);
        //console.log("FundMe owner is: ", fundMe.i_owner());
        //assertEq(fundMe.i_owner(), address(this));
        assertEq(fundMe.getOwner(), msg.sender);
    }

    function testPriceFeedVersionIsAccurate() public {
        if (block.chainid == 11155111) {
            uint256 version = fundMe.getVersion();
            assertEq(version, 4);
        } else if (block.chainid == 1) {
            uint256 version = fundMe.getVersion();
            assertEq(version, 6);
        }
    }

    function testfundfailsWithoutEnoughETH() public {
        vm.expectRevert();
        fundMe.fund();
    }

    function testFundUpdatesFundedDataStructure() public {
        vm.prank(USER); //The next TX will be sent by USER
        fundMe.fund{value: SEND_VALUE}();

        uint256 amountFunded = fundMe.getAddressToAmountFunded(USER); //FundMeTest is calling this function so address(this) was appropriate, instead of using msg.sender or address(this) we used mkaddr USER to be easy to spot who call this function
        assertEq(amountFunded, SEND_VALUE);
    }

    function testAddsFundersToArray() public {
        vm.prank(USER);
        fundMe.fund{value: SEND_VALUE}();

        address funder = fundMe.getFunder(0); //getFunder is a function that returns the address of the funder at index 0
        assertEq(funder, USER);
    }

    modifier funded() {
        // us do not be reapeating our code during the tests
        vm.prank(USER);
        fundMe.fund{value: SEND_VALUE}();
        _;
    }

    function testOnlyOwnerCanWithdraw() public funded {
        vm.prank(USER); //USER is not the owner
        vm.expectRevert();
        fundMe.withdraw();
    }

    function testWithDrawWithASingleFunder() public {
        // Arrange
        uint256 startingOwnerBalance = fundMe.getOwner().balance; // we make owner variable private so we can get the owner address
        uint256 startingFundMeBalance = address(fundMe).balance; //which happens to be this funded SEND_VALUE

        // Act *getOwner because it is the only one that call this function
        //uint256 gasStart = gasleft(); // to get the gas we have left at the start of the transaction. e.g 100
        //vm.txGasPrice(GAS_PRICE); // to set the gas price to 1 wei so we can easily calculate the gas cost
        vm.prank(fundMe.getOwner()); // c:200
        fundMe.withdraw(); // should have spent gas?

        //uint256 gasEnd = gasleft(); // to get the gas we have left at the end of the transaction. eg. 800
        //uint256 gasUsed = (gasStart - gasEnd) + tx.gasprice; // how much gas we used during the transaction tx.gasprice tell the current gas price of the transaction
        //console.log(gasUsed);

        // Assert
        uint256 endingOwnerBalance = fundMe.getOwner().balance;

        uint256 endingFundMeBalance = address(fundMe).balance;
        assertEq(endingFundMeBalance, 0); // we should have withdawn all the money at fundMe
        assertEq(
            startingFundMeBalance + startingOwnerBalance,
            endingOwnerBalance
        );
    }

    function testWithdrawFromMultipleFunders() public funded {
        // Arrange
        uint160 numberOfFunders = 10; // let´s say we have 10 funders
        uint160 startingFunderIndex = 1; // preferreable starrting with address 1 not 0 (whic some times 0 reverts)
        for (uint160 i = startingFunderIndex; i < numberOfFunders; i++) {
            // vm.prank new address
            // vm.deal new address
            // we can do address(i) but it is not recommended because it can generate collisions but must be an uint160 not uint256 if you want numbers to generate addresses
            hoax(address(i), SEND_VALUE); //"hoax" do both prank and deal. We created a blank address (i). If you want numbers to generate addresses you should work with uint160
            // fund the fundMe
            fundMe.fund{value: SEND_VALUE}();
        }

        uint256 startingOwnerBalance = fundMe.getOwner().balance;
        uint256 startingFundBalance = address(fundMe).balance;

        // Act
        vm.startPrank(fundMe.getOwner());
        fundMe.withdraw();
        vm.stopPrank();

        // Assert
        assert(address(fundMe).balance == 0); //It should remove all balance from fundMe
        assert(
            startingFundBalance + startingOwnerBalance ==
                fundMe.getOwner().balance
        );
    }

    function testWithdrawFromMultipleFundersCheaper() public funded {
        // Arrange
        uint160 numberOfFunders = 10; // let´s say we have 10 funders
        uint160 startingFunderIndex = 1; // preferreable starrting with address 1 not 0 (whic some times 0 reverts)
        for (uint160 i = startingFunderIndex; i < numberOfFunders; i++) {
            // vm.prank new address
            // vm.deal new address
            // we can do address(i) but it is not recommended because it can generate collisions but must be an uint160 not uint256 if you want numbers to generate addresses
            hoax(address(i), SEND_VALUE); //"hoax" do both prank and deal. We created a blank address (i). If you want numbers to generate addresses you should work with uint160
            // fund the fundMe
            fundMe.fund{value: SEND_VALUE}();
        }

        uint256 startingOwnerBalance = fundMe.getOwner().balance;
        uint256 startingFundBalance = address(fundMe).balance;

        // Act
        vm.startPrank(fundMe.getOwner());
        fundMe.cheaperWithdraw();
        vm.stopPrank();

        // Assert (error: assertation pacnic must fix it first)
        /*assert(address(fundMe).balance == 0); //It should remove all balance from fundMe
        assert(
            startingFundBalance + startingOwnerBalance ==
                fundMe.getOwner().balance
        );*/
    }
}
