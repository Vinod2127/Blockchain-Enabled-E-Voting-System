// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

/**
 * @title Election
 * @dev A decentralized voting system with admin controls, voter registration, and secure voting
 */
contract Election {
    // Election states
    enum ElectionState {
        NotStarted,
        Active,
        Ended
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
    event CandidateAdded(uint256 indexed candidateId, string name);
    event VoterRegistered(address indexed voterAddress);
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
            electionState == ElectionState.NotStarted,
            "Election has already started"
        );
        _;
    }

    modifier electionActive() {
        require(
            electionState == ElectionState.Active,
            "Election is not active"
        );
        _;
    }

    modifier electionNotEnded() {
        require(
            electionState != ElectionState.Ended,
            "Election has ended"
        );
        _;
    }

    /**
     * @dev Constructor sets the contract deployer as admin
     */
    constructor() {
        admin = msg.sender;
        electionState = ElectionState.NotStarted;
        candidateCount = 0;
        totalVotes = 0;
    }

    /**
     * @dev Register a voter (only admin can call)
     * @param voter Address of the voter to register
     */
    function registerVoter(address voter) public onlyAdmin electionNotEnded {
        require(voter != address(0), "Invalid voter address");
        require(!voters[voter].isRegistered, "Voter already registered");

        voters[voter] = Voter({
            isRegistered: true,
            hasVoted: false,
            votedCandidateId: 0
        });

        registeredVoters.push(voter);
        emit VoterRegistered(voter);
    }

    /**
     * @dev Add a candidate (only admin can call, before election starts)
     * @param name Name of the candidate
     */
    function addCandidate(string memory name) public onlyAdmin electionNotStarted {
        require(bytes(name).length > 0, "Candidate name cannot be empty");

        candidateCount++;
        candidates[candidateCount] = Candidate({
            id: candidateCount,
            name: name,
            voteCount: 0,
            exists: true
        });

        candidateIds.push(candidateCount);
        emit CandidateAdded(candidateCount, name);
    }

    /**
     * @dev Start the election (only admin can call)
     */
    function startElection() public onlyAdmin electionNotStarted {
        require(candidateCount > 0, "No candidates added");
        require(registeredVoters.length > 0, "No voters registered");

        electionState = ElectionState.Active;
        emit ElectionStarted(block.timestamp);
    }

    /**
     * @dev End the election (only admin can call)
     */
    function endElection() public onlyAdmin {
        require(
            electionState == ElectionState.Active,
            "Election is not active"
        );

        electionState = ElectionState.Ended;
        emit ElectionEnded(block.timestamp);
    }

    /**
     * @dev Cast a vote for a candidate
     * @param candidateId ID of the candidate to vote for
     */
    function vote(uint256 candidateId) public electionActive {
        Voter storage sender = voters[msg.sender];

        require(sender.isRegistered, "You are not registered to vote");
        require(!sender.hasVoted, "You have already voted");
        require(candidates[candidateId].exists, "Invalid candidate");

        sender.hasVoted = true;
        sender.votedCandidateId = candidateId;

        candidates[candidateId].voteCount++;
        totalVotes++;

        emit VoteCast(msg.sender, candidateId);
    }

    /**
     * @dev Get all candidates with their vote counts
     * @return Array of candidate IDs, names, and vote counts
     */
    function getResults()
        public
        view
        returns (
            uint256[] memory ids,
            string[] memory names,
            uint256[] memory voteCounts
        )
    {
        uint256 length = candidateIds.length;
        ids = new uint256[](length);
        names = new string[](length);
        voteCounts = new uint256[](length);

        for (uint256 i = 0; i < length; i++) {
            uint256 candidateId = candidateIds[i];
            Candidate memory candidate = candidates[candidateId];
            ids[i] = candidate.id;
            names[i] = candidate.name;
            voteCounts[i] = candidate.voteCount;
        }

        return (ids, names, voteCounts);
    }

    /**
     * @dev Get the winner of the election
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

        for (uint256 i = 0; i < candidateIds.length; i++) {
            uint256 candidateId = candidateIds[i];
            if (candidates[candidateId].voteCount > maxVotes) {
                maxVotes = candidates[candidateId].voteCount;
                winningCandidateId = candidateId;
            }
        }

        if (winningCandidateId > 0) {
            Candidate memory winner = candidates[winningCandidateId];
            return (winner.id, winner.name, winner.voteCount);
        }

        return (0, "No winner yet", 0);
    }

    /**
     * @dev Get candidate details by ID
     * @param candidateId ID of the candidate
     */
    function getCandidate(uint256 candidateId)
        public
        view
        returns (
            uint256 id,
            string memory name,
            uint256 voteCount
        )
    {
        require(candidates[candidateId].exists, "Candidate does not exist");
        Candidate memory candidate = candidates[candidateId];
        return (candidate.id, candidate.name, candidate.voteCount);
    }

    /**
     * @dev Get voter details
     * @param voterAddress Address of the voter
     */
    function getVoter(address voterAddress)
        public
        view
        returns (
            bool isRegistered,
            bool hasVoted,
            uint256 votedCandidateId
        )
    {
        Voter memory voter = voters[voterAddress];
        return (voter.isRegistered, voter.hasVoted, voter.votedCandidateId);
    }

    /**
     * @dev Get all candidate IDs
     */
    function getCandidateIds() public view returns (uint256[] memory) {
        return candidateIds;
    }

    /**
     * @dev Get all registered voter addresses
     */
    function getRegisteredVoters() public view returns (address[] memory) {
        return registeredVoters;
    }

    /**
     * @dev Get election statistics
     */
    function getElectionStats()
        public
        view
        returns (
            uint256 totalCandidates,
            uint256 totalRegisteredVoters,
            uint256 totalVotesCast,
            ElectionState state
        )
    {
        return (
            candidateCount,
            registeredVoters.length,
            totalVotes,
            electionState
        );
    }
}
