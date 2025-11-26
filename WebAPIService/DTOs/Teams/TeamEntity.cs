using Newtonsoft.Json;
using System.Collections.Generic;
using WebApiService.DTOs.Common;

namespace WebApiService.DTOs.Teams
{
    public class TeamInfo
    {
        public int teamId { set; get; }
        public string teamName { set; get; }
    }
    public class TeamBase : TeamInfo
    {
        public string teamDescription { set; get; }
        public string teamImageUrl { set; get; }
        public int teamType { set; get; }
        public int teamCreatedBy { set; get; }
        public bool isDisabled { set; get; }
        public string teamMetaData { set; get; } = JsonConvert.SerializeObject(new TeamMetaData());
    }

    public class TeamMetaData
    {
        public bool invitationFlow { get; set; } = true;
        public bool applicableForSocial { get; set; } = true;
        public bool applicableForContentAssignment { get; set; } = false;
    }

    public class TeamDetails : TeamBase
    {
        public int enrolledTeamMemberCount { set; get; }
        public int membershipApprovalPendingRequestCount { get; set; }
        public List<TeamMemberDetails> memberDetails { set; get; }

        public TeamDetails()
        {
            memberDetails = new List<TeamMemberDetails>();
        }
    }

    public class TeamEntity : TeamBase
    {
        public List<TeamMember> memberCollection { set; get; }
        public List<Dictionary<string, string>> packageAsUserList { set; get; }
    }

    public class LearningTeamData
    {
        public List<UserTeamEntity> myTeams { set; get; }
        public List<TeamEntity> recommendedTeams { set; get; }
    }

    public class UserTeamEntity : TeamEntity
    {
        public int memberStatus { set; get; }
        public List<TeamMember> requestedMemberCollection { set; get; }
    }
    public class TeamMember : UserWithMetaData
    {
        public int teamId { set; get; }
        public int memberId { set; get; }
        public int memberRole { set; get; }
        public int memberStatus { set; get; }

    }

    public class TeamMemberDetails
    {
        public int userId { set; get; }
        public int memberRole { set; get; }
        public int memberStatus { set; get; }
        public string ProfilePic { set; get; }
        public string userFullName { set; get; }
    }

    public class UnMapTeamMembers
    {
        public int teamId { get; set; }
        public List<int> teamMemberIds { get; set; } = new List<int>();
    }

    public enum TeamMemberStatusEnum
    {
        INVITED = 1,
        ENROLLED = 2,
        REJECTED = 3,
        UNENROLLED = 4,
        REQUESTED = 5

    }

    public enum TeamMemberRoleEnum
    {
        OWNER = 0,
        MEMBER = 1
    }
    public class TeamWithUserDetails:TeamBase
    {
        public int memberId { get; set; }
        public int  memberStatus { get; set; }
        public int memberRole { get; set; }
        public string profilePic { get; set; }
        public string displayName { get; set; }

    }
}
