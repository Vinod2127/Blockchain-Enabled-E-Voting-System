// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

/**
 * @title Election
 * @dev Implements a secure, transparent blockchain-based voting system
 * @notice This contract allows an admin to manage elections, register voters, add candidates, and voters to cast votes
 */
contract Election {
    // Election states
    enum ElectionState {
        NOT_STARTED,
        ONGOING,
        ENDED
    }

    // Candidate structure
    struct Candidate {
        uint256 id;
        string name;
        uint256 voteCount;
        bool exists;
    }

    // Voter structure
    struct Voter {
        bool isRegistered;
        bool hasVoted;
        uint256 votedCandidateId;
    }

    // State variables
    address public admin;
    ElectionState public electionState;
    uint256 public candidateCount;
    uint256 public totalVotes;

    // Mappings
    mapping(uint256 => Candidate) public candidates;
    mapping(address => Voter) public voters;

    // Arrays to track candidates and voters
    uint256[] public candidateIds;
    address[] public registeredVoters;

    // Events
    event VoterRegistered(address indexed voterAddress);
    event CandidateAdded(uint256 indexed candidateId, string name);
    event ElectionStarted(uint256 timestamp);
    event ElectionEnded(uint256 timestamp);
    event VoteCast(address indexed voter, uint256 indexed candidateId);

    // Modifiers
    modifier onlyAdmin() {
        require(msg.sender == admin, "Only admin can perform this action");
        _;
    }

    modifier electionNotStarted() {
        require(
            electionState == ElectionState.NOT_STARTED,
            "Election has already started"
        );
        _;
    }

    modifier electionOngoing() {
        require(
            electionState == ElectionState.ONGOING,
            "Election is not ongoing"
        );
        _;
    }

    modifier electionNotEnded() {
        require(
            electionState != ElectionState.ENDED,
            "Election has ended"
        );
        _;
    }

    modifier onlyRegisteredVoter() {
        require(voters[msg.sender].isRegistered, "You are not registered to vote");
        _;
    }

    modifier hasNotVoted() {
        require(!voters[msg.sender].hasVoted, "You have already voted");
        _;
    }

    /**
     * @dev Constructor sets the contract deployer as admin
     */
    constructor() {
        admin = msg.sender;
        electionState = ElectionState.NOT_STARTED;
        candidateCount = 0;
        totalVotes = 0;
    }

    /**
     * @dev Register a voter (only admin can register)
     * @param _voterAddress Address of the voter to register
     */
    function registerVoter(address _voterAddress) 
        public 
        onlyAdmin 
        electionNotStarted 
    {
        require(_voterAddress != address(0), "Invalid voter address");
        require(!voters[_voterAddress].isRegistered, "Voter already registered");

        voters[_voterAddress] = Voter({
            isRegistered: true,
            hasVoted: false,
            votedCandidateId: 0
        });

        registeredVoters.push(_voterAddress);
        emit VoterRegistered(_voterAddress);
    }

    /**
     * @dev Register multiple voters at once
     * @param _voterAddresses Array of voter addresses to register
     */
    function registerVoters(address[] memory _voterAddresses) 
        public 
        onlyAdmin 
        electionNotStarted 
    {
        for (uint256 i = 0; i < _voterAddresses.length; i++) {
            if (_voterAddresses[i] != address(0) && !voters[_voterAddresses[i]].isRegistered) {
                voters[_voterAddresses[i]] = Voter({
                    isRegistered: true,
                    hasVoted: false,
                    votedCandidateId: 0
                });
                registeredVoters.push(_voterAddresses[i]);
                emit VoterRegistered(_voterAddresses[i]);
            }
        }
    }

    /**
     * @dev Add a candidate (only admin can add)
     * @param _name Name of the candidate
     */
    function addCandidate(string memory _name) 
        public 
        onlyAdmin 
        electionNotStarted 
    {
        require(bytes(_name).length > 0, "Candidate name cannot be empty");

        candidateCount++;
        candidates[candidateCount] = Candidate({
            id: candidateCount,
            name: _name,
            voteCount: 0,
            exists: true
        });

        candidateIds.push(candidateCount);
        emit CandidateAdded(candidateCount, _name);
    }

    /**
     * @dev Start the election (only admin can start)
     */
    function startElection() public onlyAdmin electionNotStarted {
        require(candidateCount > 0, "Cannot start election without candidates");
        require(registeredVoters.length > 0, "Cannot start election without registered voters");

        electionState = ElectionState.ONGOING;
        emit ElectionStarted(block.timestamp);
    }

    /**
     * @dev End the election (only admin can end)
     */
    function endElection() public onlyAdmin {
        require(
            electionState == ElectionState.ONGOING,
            "Election is not ongoing"
        );

        electionState = ElectionState.ENDED;
        emit ElectionEnded(block.timestamp);
    }

    /**
     * @dev Cast a vote for a candidate
     * @param _candidateId ID of the candidate to vote for
     */
    function vote(uint256 _candidateId)
        public
        electionOngoing
        onlyRegisteredVoter
        hasNotVoted
    {
        require(candidates[_candidateId].exists, "Candidate does not exist");

        voters[msg.sender].hasVoted = true;
        voters[msg.sender].votedCandidateId = _candidateId;

        candidates[_candidateId].voteCount++;
        totalVotes++;

        emit VoteCast(msg.sender, _candidateId);
    }

    /**
     * @dev Get election results
     * @return candidateIds_ Array of candidate IDs
     * @return names Array of candidate names
     * @return voteCounts Array of vote counts for each candidate
     */
    function getResults()
        public
        view
        returns (
            uint256[] memory candidateIds_,
            string[] memory names,
            uint256[] memory voteCounts
        )
    {
        candidateIds_ = new uint256[](candidateCount);
        names = new string[](candidateCount);
        voteCounts = new uint256[](candidateCount);

        for (uint256 i = 0; i < candidateCount; i++) {
            uint256 candidateId = i + 1;
            candidateIds_[i] = candidateId;
            names[i] = candidates[candidateId].name;
            voteCounts[i] = candidates[candidateId].voteCount;
        }

        return (candidateIds_, names, voteCounts);
    }

    /**
     * @dev Get winner of the election
     * @return winnerId ID of the winning candidate
     * @return winnerName Name of the winning candidate
     * @return winnerVoteCount Vote count of the winning candidate
     */
    function getWinner()
        public
        view
        returns (
            uint256 winnerId,
            string memory winnerName,
            uint256 winnerVoteCount
        )
    {
        require(candidateCount > 0, "No candidates available");

        uint256 maxVotes = 0;
        uint256 winningCandidateId = 0;

        for (uint256 i = 1; i <= candidateCount; i++) {
            if (candidates[i].voteCount > maxVotes) {
                maxVotes = candidates[i].voteCount;
                winningCandidateId = i;
            }
        }

        if (winningCandidateId > 0) {
            return (
                winningCandidateId,
                candidates[winningCandidateId].name,
                candidates[winningCandidateId].voteCount
            );
        }

        return (0, "No winner yet", 0);
    }

    /**
     * @dev Get all candidates
     * @return candidateIds_ Array of candidate IDs
     * @return names Array of candidate names
     * @return voteCounts Array of vote counts
     */
    function getAllCandidates()
        public
        view
        returns (
            uint256[] memory candidateIds_,
            string[] memory names,
            uint256[] memory voteCounts
        )
    {
        return getResults();
    }

    /**
     * @dev Get candidate details by ID
     * @param _candidateId ID of the candidate
     * @return id Candidate ID
     * @return name Candidate name
     * @return voteCount Candidate vote count
     */
    function getCandidate(uint256 _candidateId)
        public
        view
        returns (
            uint256 id,
            string memory name,
            uint256 voteCount
        )
    {
        require(candidates[_candidateId].exists, "Candidate does not exist");
        Candidate memory candidate = candidates[_candidateId];
        return (candidate.id, candidate.name, candidate.voteCount);
    }

    /**
     * @dev Get voter details
     * @param _voterAddress Address of the voter
     * @return isRegistered Whether the voter is registered
     * @return hasVoted Whether the voter has voted
     * @return votedCandidateId ID of the candidate voted for (0 if not voted)
     */
    function getVoter(address _voterAddress)
        public
        view
        returns (
            bool isRegistered,
            bool hasVoted,
            uint256 votedCandidateId
        )
    {
        Voter memory voter = voters[_voterAddress];
        return (voter.isRegistered, voter.hasVoted, voter.votedCandidateId);
    }

    /**
     * @dev Get total number of registered voters
     * @return Total number of registered voters
     */
    function getRegisteredVotersCount() public view returns (uint256) {
        return registeredVoters.length;
    }

    /**
     * @dev Get all registered voter addresses
     * @return Array of registered voter addresses
     */
    function getRegisteredVoters() public view returns (address[] memory) {
        return registeredVoters;
    }

    /**
     * @dev Get current election state
     * @return Current election state (0: NOT_STARTED, 1: ONGOING, 2: ENDED)
     */
    function getElectionState() public view returns (ElectionState) {
        return electionState;
    }

    /**
     * @dev Check if an address is the admin
     * @param _address Address to check
     * @return True if the address is admin
     */
    function isAdmin(address _address) public view returns (bool) {
        return _address == admin;
    }

    /**
     * @dev Get total number of candidates
     * @return Total number of candidates
     */
    function getCandidateCount() public view returns (uint256) {
        return candidateCount;
    }

    /**
     * @dev Get total votes cast
     * @return Total number of votes cast
     */
    function getTotalVotes() public view returns (uint256) {
        return totalVotes;
    }
}
