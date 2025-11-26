using System;
using System.Collections.Generic;
using System.Linq;
using System.Runtime.CompilerServices;
using System.Text;
using System.Web;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;

namespace WebApiService.DTOs.Leaderboard
{
    public class LeaderboardEntity
    {
        public LeaderboardUserInfo currentUserData { set; get; }
        public List<LeaderboardUserInfo> allUsers { set; get; }
		public int totalUsersCount { get; set; }
		public int searchCount { get; set; }
        public int? minYear { get; set; }
        public int? minMonth { get; set; }
    }

    public class LeaderboardUserInfo
    {
        public long? userRank { set; get; }
        public int userId { set; get; }
        public decimal userScore { set; get; }
        public string userFullName { set; get; }
        public string userImage { get; set; }
        public int totalCount { get; set; }
        public List<OrganizationMetaField> userMetaFields { set; get; }
    }
    public class LeaderboardDataRequest
    {
        public int userId { set; get; }
        public int fromIndex { set; get; }

        public int recordCount { set; get; }

        public List<OrganizationMetaFieldForFilter> filterDataCriteria { set; get; }
        public int programId { get; set; }
		public string searchText { get; set; }
        public int? fromYear { get; set; }
        public int? fromMonth { get; set; }
        public int? toYear { get; set; }
        public int? toMonth { get; set; }
        public bool loadFromDB { get; set; }
        public List<string> skillIds { get; set; }
    }
    public class LeaderboardDTO
    {
        public long? userRank { set; get; }
        public int userId { set; get; }
        public decimal userScore { set; get; }
        public string userImage { get; set; }
        public string firstName { set; get; }
        public string lastName { set; get; }
        public string userName { set; get; }
        public string email { set; get; }
    }
    public class LeaderboardCache
    {
        public LeaderboardEntity leaderboardEntity { get; set; }
        public DateTime CreatedOn { get; set; }
    }

    public class LeaderBoardOverrideRequest
    {
        public string eventName { get; set; }
        public int entityId { get; set; }
        public decimal? points { get; set; }
    }
}