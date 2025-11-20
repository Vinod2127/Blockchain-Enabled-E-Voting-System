// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title Election
 * @dev A simple blockchain-based e-voting system.
 * Admin can add candidates, register voters, start and end the election.
 * Voters can vote once if registered and election is active.
 * Voting is pseudo-anonymous as transactions are public, but voter addresses are not stored with votes.
 */
contract Election is Ownable {
    struct Candidate {
        string name;
        uint256 voteCount;
    }

    Candidate[] public candidates;
    mapping(address => bool) public registeredVoters;
    mapping(address => bool) public hasVoted;
    enum State { NotStarted, Active, Ended }
    State public electionState;

    event Voted(uint256 indexed candidateId, address voter);
    event ElectionStarted();
    event ElectionEnded();

    constructor() Ownable(msg.sender) {
        electionState = State.NotStarted;
    }

    /**
     * @dev Add a new candidate. Only owner can call.
     * @param _name Name of the candidate.
     */
    function addCandidate(string memory _name) public onlyOwner {
        require(electionState == State.NotStarted, "Election has already started");
        candidates.push(Candidate(_name, 0));
    }

    /**
     * @dev Register a voter. Only owner can call.
     * @param _voter Address of the voter.
     */
    function registerVoter(address _voter) public onlyOwner {
        require(electionState == State.NotStarted, "Election has already started");
        registeredVoters[_voter] = true;
    }

    /**
     * @dev Start the election. Only owner can call.
     */
    function startElection() public onlyOwner {
        require(electionState == State.NotStarted, "Election already started or ended");
        electionState = State.Active;
        emit ElectionStarted();
    }

    /**
     * @dev End the election. Only owner can call.
     */
    function endElection() public onlyOwner {
        require(electionState == State.Active, "Election not active");
        electionState = State.Ended;
        emit ElectionEnded();
    }

    /**
     * @dev Vote for a candidate. Voter must be registered, not voted, and election active.
     * @param _candidateId Index of the candidate.
     */
    function vote(uint256 _candidateId) public {
        require(registeredVoters[msg.sender], "Voter not registered");
        require(!hasVoted[msg.sender], "Voter has already voted");
        require(electionState == State.Active, "Election not active");
        require(_candidateId < candidates.length, "Invalid candidate ID");

        hasVoted[msg.sender] = true;
        candidates[_candidateId].voteCount++;
        emit Voted(_candidateId, msg.sender);
    }

    /**
     * @dev Get the list of candidates with their vote counts.
     * @return Array of candidates.
     */
    function getResults() public view returns (Candidate[] memory) {
        return candidates;
    }

    /**
     * @dev Get the total number of candidates.
     * @return Number of candidates.
     */
    function getCandidateCount() public view returns (uint256) {
        return candidates.length;
    }

    /**
     * @dev Check if a voter is registered.
     * @param _voter Address to check.
     * @return True if registered.
     */
    function isRegistered(address _voter) public view returns (bool) {
        return registeredVoters[_voter];
    }

    /**
     * @dev Check if a voter has voted.
     * @param _voter Address to check.
     * @return True if voted.
     */
    function hasVoterVoted(address _voter) public view returns (bool) {
        return hasVoted[_voter];
    }
}