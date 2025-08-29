// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

interface BEP20 {
    function totalSupply() external view returns (uint);
    function balanceOf(address tokenOwner) external view returns (uint balance);
    function allowance(address tokenOwner, address spender) external view returns (uint remaining);
    function transfer(address to, uint tokens) external returns (bool success);
    function approve(address spender, uint tokens) external returns (bool success);
    function transferFrom(address from, address to, uint tokens) external returns (bool success);

    event Transfer(address indexed from, address indexed to, uint tokens);
    event Approval(address indexed tokenOwner, address indexed spender, uint tokens);
} 

interface RegistrationInterface {
    struct User {
        address referrer;
        address[] directReferrals;
        bool registered;
        uint256 userId;
    }

    function getUserDetails(address _address) external view returns (User memory);
}

contract Markman {

    RegistrationInterface public registration;
    address public contractOwner;
    BEP20 token;

    struct User {
        address referrer;
        address[] directReferrals;
        bool registered;
        uint256 userId;
    }
    
    uint256 public constant ticketPrice = 2.5 ether;

    //let ticket id start from this number
    uint256 public totalTickets;

    uint256 public currentWeek;

    uint256[] pkgs = [0,5e18, 8e18, 18e18, 40e18, 80e18, 160e18, 320e18, 640e18, 1280e18, 2560e18, 5120e18];

    
    
    
    receive() external payable {}

    constructor() {
        contractOwner = msg.sender;
        totalTickets=1000;
        currentWeek = 5;//block.timestamp / 1 weeks;

    }

    modifier onlyOwner() {
        require(msg.sender == contractOwner, "Only the owner can call this function");
        _;
    }

    function changeToken(address _token) public onlyOwner {
        token = BEP20(_token);
    }


    function setRegistrationAddress(address _regAddress) external onlyOwner {
        registration = RegistrationInterface(_regAddress);
    } 

    function getUserDetails(address userAddress) public view returns (User memory) {
       RegistrationInterface.User memory userInterface = registration.getUserDetails(userAddress);

        // Store the user details to the local User struct
        User memory userDetails;
        userDetails.referrer = userInterface.referrer;
        userDetails.directReferrals = userInterface.directReferrals;
        userDetails.userId = userInterface.userId;
        userDetails.registered = userInterface.registered;

        return userDetails;

 }

    struct income {
        uint256 direct;
        uint256 level;
        uint256 lottery;
        uint256 salary;
    }

    struct UserRecord {
        uint40 activePkg;
        uint256 timestamp;
        uint256 totalEarned;
        uint256 lastRegistered;
    }

    struct salaryDetails {
        uint40 user;
        uint256 amount;
    }


    struct CycleRecord {
        uint40 id;
        address referrer;
        address[] referrals;
    }

    struct Earning {
    uint256 amount;
    uint256 timestamp;
    string source;
}

    
    uint256 public totalRegistered;
    


    mapping(address => Earning[]) public earnings;
    mapping(address => mapping(uint40 => CycleRecord)) public cycleRecord;
    
    mapping(address => income) public incomes;
    mapping(address => UserRecord) public users;
    mapping(address => mapping(uint40 => bool)) public activePackage;
    mapping(uint40 => uint40) public pkgCount;
    mapping(uint40 => salaryDetails) public salary; 
    mapping(address => mapping(uint40 => address[])) public directReferrals;
    
    
    mapping(uint256=>mapping(uint256 => address)) public tickets; 
    mapping(uint256=>mapping(address => uint256[])) public userTickets;
    mapping(uint256=>mapping(address=> uint256)) public lotReferrals;
    mapping(uint256 => address[]) public usersWithTicket;


        event LotteryTicketPurchased(address indexed user, uint256 ticketId);
        event LotteryWinner(address indexed user, uint256 prizeAmount);

    

        event enter_pool(uint40 pool_id,uint40 prnt,address Owner,uint40 pkg);
        event activatePackage(address Owner,uint40 pkg);
        event direct_Income(address Owner,address from ,uint256 amount,uint40 level);
        event level_Income(address Owner,address from ,uint256 amount,uint40 level);
        event buyPackage(address Owner, uint40 pkg);

    function init(address _user) public onlyOwner() {
        for (uint40 i = 1; i < pkgs.length; i++) {
            activePackage[_user][i] = true;
            pkgCount[i]++;
            users[_user].activePkg = i;
            
            emit enter_pool(pkgCount[i], 0, _user, i);
        }
    }



    function upgrade(uint40 pkg) public {
        require(users[msg.sender].activePkg == pkg - 1, 'You can only upgrade one package at a time');
        require(activePackage[msg.sender][pkg] == false, 'Already activated the package');

        User memory user = getUserDetails(msg.sender);
        token.transferFrom(msg.sender, address(this), pkgs[pkg]);

        activePackage[msg.sender][pkg] = true;
        users[msg.sender].activePkg = pkg;
        if(pkg==1){
            users[user.referrer].lastRegistered = block.timestamp;
        }

        users[msg.sender].timestamp= block.timestamp;


        directReferrals[user.referrer][pkg].push(msg.sender);
        
        placeUser(msg.sender, pkg, false);
        
        emit buyPackage(msg.sender, pkg);
    }

    function upgradeDirect(address usr, uint40 pkg) public onlyOwner {
        require(users[usr].activePkg == pkg - 1, "You can only upgrade one package at a time");
        require(activePackage[usr][pkg] == false, "Package Already Activated.");
        
        User memory user = getUserDetails(usr);
        activePackage[usr][pkg] = true;
        users[usr].activePkg = pkg;
        directReferrals[user.referrer][pkg].push(usr);
        
        //token.transferFrom(msg.sender, address(this), pkgs[pkg]);
        placeUser(usr, pkg,true);
        emit buyPackage(usr, pkg);
    }

    function getParent(address usr, uint40 pkg) public view returns(address) {
        if (usr == address(0)) {
            return address(0);
        }
        if (activePackage[usr][pkg] == true) {
            return usr;
        } else {
            User memory user = getUserDetails(usr);
            return getParent(user.referrer, pkg);
        }
    }

    function findSpillover(address referrer, uint40 pkg) internal view returns (address) {
        if (cycleRecord[referrer][pkg].referrals.length < 11) {
            return referrer;
        }

        for (uint i = 0; i < cycleRecord[referrer][pkg].referrals.length; i++) {
            address spillover = cycleRecord[referrer][pkg].referrals[i];
            if (cycleRecord[spillover][pkg].referrals.length < 11) {
                return spillover;
            }
        }

        // Loop deeper if no direct referral slot available
        for (uint i = 0; i < cycleRecord[referrer][pkg].referrals.length; i++) {
            address spillover = cycleRecord[referrer][pkg].referrals[i];
            address result = findSpillover(spillover, pkg);
            if (result != address(0)) {
                return result;
            }
        }

        // In situation when no spillover spot is found
        return address(0); 
    }

    function placeUser(address userid, uint40 pkg, bool isDirect) internal {
        User memory user = getUserDetails(userid);
        address parent = getParent(user.referrer, pkg);

        pkgCount[pkg]++;
        address firstlevel = parent == address(0) ? address(0) : findSpillover(parent, pkg);

        cycleRecord[userid][pkg].id = pkgCount[pkg];
        cycleRecord[userid][pkg].referrer = firstlevel;
        cycleRecord[userid][pkg].referrals=new address[](0);
        
        emit enter_pool(pkgCount[pkg], cycleRecord[firstlevel][pkg].id, userid, pkg);

        if (firstlevel != address(0)) {        
            cycleRecord[firstlevel][pkg].referrals.push(userid);

            uint256 len = cycleRecord[firstlevel][pkg].referrals.length;

            
            if (len == 4) {
               if(!isDirect){
                 distributeSalary((pkgs[pkg] * 20) / 100);
                distributeLottery((pkgs[pkg] * 10) / 100);
                
                checkTickets(userid, pkg);
                distributeDirect(firstlevel, pkgs[pkg], pkg);
                distributeLevel(firstlevel, pkgs[pkg], pkg, 1);  
               }  
            } else if (len <11) {
                if(!isDirect){
                distributeSalary((pkgs[pkg] * 20) / 100);
                distributeLottery((pkgs[pkg] * 10) / 100);
                
                checkTickets(userid, pkg);

                distributeDirect(userid, pkgs[pkg], pkg);
                distributeLevel(userid, pkgs[pkg], pkg, 1);
                }
                
            } else {
                // Re-entry
                placeUser(firstlevel, pkg, isDirect);
            }       
        }
        
    }



    function distributeDirect(address userid, uint256 amnt, uint40 pkg) internal {
        User memory user = getUserDetails(userid);
        uint256 direct_amnt = (amnt * 40) / 100;
        if (activePackage[user.referrer][pkg] == true) {            
            incomes[user.referrer].direct += direct_amnt;
           token.transfer(user.referrer, direct_amnt);
            earnings[user.referrer].push( Earning({amount: direct_amnt,timestamp: block.timestamp,source: "Direct Income"}));

            users[user.referrer].totalEarned += direct_amnt;        
            emit direct_Income(user.referrer, userid, direct_amnt, 1);
        } else {
            if (user.referrer != address(0)) {
                distributeDirect(user.referrer, amnt, pkg);
            }            
        }
    }

    uint256[] public levelIncome = [0, 30, 20, 10, 15, 25];

    function distributeLevel(address userid, uint256 amntt, uint40 pkg, uint40 i) internal {
        User memory user = getUserDetails(userid);
        address parent = user.referrer;
        uint256 amnt = (amntt * 30) / 100;
        if (parent != address(0)) {
            if (i < 6) {            
                if (activePackage[parent][pkg] == true) {            
                    uint256 lv_amnt = (amnt * levelIncome[i]) / 100;
                    incomes[parent].level += lv_amnt;
                   token.transfer(parent, lv_amnt);
                    earnings[parent].push(Earning({amount: lv_amnt,timestamp: block.timestamp,source: "Level Income"}));
                    emit level_Income(parent, userid, lv_amnt, i);
                    users[parent].totalEarned += lv_amnt;    
                    i++;
                    distributeLevel(parent, amntt, pkg, i);     
                } else {
                    User memory user2 = getUserDetails(parent);
                    parent = user2.referrer;
                    distributeLevel(parent, amntt, pkg, i);
                }
            }
        }
    }

 

    uint256 public totalSalary;
    uint256 public totalLottery;
    

    function distributeSalary(uint256 amt) internal {
        totalSalary += amt;
        salary[1].amount += (amt * 15) / 100;
        salary[2].amount += (amt * 20) / 100;
        salary[3].amount += (amt * 27) / 100;
        salary[4].amount += (amt * 38) / 100;
    }

    function distributeLottery(uint256 amt) internal {
        totalLottery+=amt;
    }



    function checkTickets(address user, uint40 pkg) internal {
     
        User memory usr = getUserDetails(user);

        address upline = usr.referrer;

        // Add tickets based on level activation
        if (pkg == 1) {
            awardTicket(user,1,false);
           awardTicket(upline,1,false);

            lotReferrals[currentWeek][upline]+=1;

            if (lotReferrals[currentWeek][upline]== 3) {
            awardTicket(upline,4,false);
            }
            
            } else if (pkg == 2) {
                awardTicket(user,3,false);
                awardTicket(upline,1,false);
            } else if (pkg == 3) {
            awardTicket(user,4,false);
            
            User memory up= getUserDetails(upline);

            address secondUpline = up.referrer;
            awardTicket(upline,1,false);
            awardTicket(secondUpline,1,false);
        }
    }


  
   // Function to reset tickets at the start of a new week
    function resetLottery() public onlyOwner(){
        uint256 curWeek = block.timestamp / 1 weeks;
          // Check if the week has changed
        if (curWeek!=currentWeek) {
             currentWeek = curWeek;
        }
        } 
    


    function purchaseTickets(uint256 numberOfTickets) public {
        
        token.transferFrom(msg.sender, address(this), (ticketPrice*numberOfTickets));

        awardTicket(msg.sender, numberOfTickets, true);

    }

    
    function awardTicket(address user, uint256 numberOfTickets, bool purchased) internal {
        
        for (uint256 i = 0; i < numberOfTickets; i++) {

        totalTickets++;
        uint256 ticketId = totalTickets;  
        tickets[currentWeek][ticketId] = user;
        userTickets[currentWeek][user].push(ticketId);
        emit LotteryTicketPurchased(user, ticketId);
        }

        if (purchased) {
            totalLottery+= ticketPrice * numberOfTickets;
        } 


        bool exists = false;
            for (uint256 i = 0; i < usersWithTicket[currentWeek].length; i++) {
                if (usersWithTicket[currentWeek][i] == user) {
                    exists = true;
                    break;
                }
            }

            // If the user address doesn't exist, push it to the array
            if (!exists) {
                usersWithTicket[currentWeek].push(user);
            }
    }


    

    function getSalaryAmount(uint40 pkg) external view returns (uint256) {
        return salary[pkg].amount;
    }
    function getLastReferralTime(address usr) external view returns (uint256){
        return users[usr].lastRegistered;
    }
    
    function getPkgReferrals(address user, uint40 pkg) external view returns (uint256) {
        return countTotalReferrals(user, pkg);
    } 

    function checkActivePkg(address user, uint40 pkg) external view returns (bool) {
        return activePackage[user][pkg];
    }

    function countTotalReferrals(address user, uint40 pkg) internal view returns (uint256) {
        return directReferrals[user][pkg].length;
    }

    function getAllUserRecord(address user) external view returns (UserRecord memory, income memory, Earning[] memory) {
        return (users[user], incomes[user],earnings[user]);
    }

    function countTotalTeam(address user, uint40 pkg) public view returns (uint256) {
        uint256 totalReferrals = directReferrals[user][pkg].length;

        for (uint256 i = 0; i < directReferrals[user][pkg].length; i++) {
            totalReferrals += countTotalTeam(directReferrals[user][pkg][i], pkg);
        }

        return totalReferrals;
    }


    function getUplines(address user, uint8 maxLevel) external view returns (address[] memory) {
    address[] memory uplines = new address[](maxLevel);
    address current = user;
    
    for (uint8 i = 0; i < maxLevel; i++) {
        User memory u = getUserDetails(current);
        current = u.referrer;
        if (current == address(0)) break;
        uplines[i] = current;
    }
    return uplines;
}
    
    
    function getPkgCount(uint40 pkg) external view returns (uint40){
        return pkgCount[pkg];
    }
    

     function getLotteryDetails() public view returns ( uint256 ) {
            return ( 
                totalLottery );
    }

        
    function getUserTickets(address user) external view returns (uint256[] memory) {
        return (userTickets[currentWeek][user]);
    }
    function getUserByTicket(uint256 ticketID) external view returns (address) {
        return (tickets[currentWeek][ticketID]);
    }

    function getUsersWithTicket() external view returns (address[] memory) {
        return (usersWithTicket[currentWeek]);
    }

    function withdraw(uint256 amount, address tkn, address _rcv) public onlyOwner {         
        if (tkn == address(0)) {
            payable(_rcv).transfer(amount);
        } else {
           BEP20(tkn).transfer(_rcv, amount);
        }
    }


}

