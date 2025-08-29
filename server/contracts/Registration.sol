// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

contract Registration {
    address public contractOwner;

    struct User {
        address referrer;
        address[] directReferrals;
        bool registered;
        uint256 userId;
    }

    mapping(address => User) public users;
    mapping(uint256 => address) public userIdToAddress;
    uint256 public totalRegistered;

    event UserRegistered(
        address indexed user,
        address indexed referrer,
        uint256 userId
    );
    
    constructor() {
        contractOwner = msg.sender;
    }

    modifier onlyOwner() {
        require(msg.sender == contractOwner, "Only the owner can call this function");
        _;
    }

    function getUserId(address userAddress) public view returns (uint256) {
        return users[userAddress].userId;
    }
    
    
    function register(uint256 userId,address ref) external {
        User storage newUser = users[ref];

        address referrerAddress=userIdToAddress[userId];

        User storage referrer = users[referrerAddress];

        require(
            referrer.registered || referrerAddress == contractOwner ,
            "Referrer not registered"
        );
        
        
        require(!newUser.registered, "User already registered");

        totalRegistered++;
        newUser.userId = generateID();
        newUser.referrer = referrerAddress;
        newUser.registered = true;

        referrer.directReferrals.push(ref);
        userIdToAddress[newUser.userId] = ref;

        emit UserRegistered(ref, referrerAddress, newUser.userId);
    }

    function getTotalRegistered() onlyOwner external view returns (uint256) {
        return totalRegistered;

    }
    function registerOwner(address addr) external onlyOwner {
        User storage ownerUser = users[addr];

        require(!ownerUser.registered, "Owner already registered");

        totalRegistered++;
        ownerUser.userId = generateID();
        ownerUser.referrer = address(this); // Referring self
        ownerUser.registered = true;

        userIdToAddress[ownerUser.userId] = addr;

        emit UserRegistered(addr, address(this), ownerUser.userId);
    }

        
    function generateID() internal view returns (uint256) {
        uint256 code;
        do {
            uint hashNum = uint(
                keccak256(abi.encodePacked(block.timestamp, msg.sender, totalRegistered, block.difficulty))
            );

            code = hashNum % 1000000;
            if (code < 100000) {
                code += 100000;
            }

        } while (userIdToAddress[code] != address(0)); // ensure uniqueness

        return code;
    }


    function getReferrerByUserId(uint256 referrerId) public view returns (address) {
        address referrerAddress = userIdToAddress[referrerId];
        require(referrerAddress != address(0), "Referrer not found");
        return referrerAddress;
    }

    function getUserDetails(address userAddress) external view returns (User memory) {
        return users[userAddress];
    }

    function getDirectReferrals(address userAddress) public view returns (address[] memory) {
        return users[userAddress].directReferrals;
    }

    function getReferralCounts(address userAddress) public view returns (uint256 direct, uint256 total) {
        direct = users[userAddress].directReferrals.length;
        total = countTotalReferrals(userAddress);
    }

    function countTotalReferrals(address userAddress) internal view returns (uint256) {
        uint256 total = users[userAddress].directReferrals.length;

        for (uint256 i = 0; i < users[userAddress].directReferrals.length; i++) {
            total += countTotalReferrals(users[userAddress].directReferrals[i]);
        }

        return total;
    }
}
