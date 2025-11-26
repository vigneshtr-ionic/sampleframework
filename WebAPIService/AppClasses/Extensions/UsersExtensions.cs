using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;

namespace WebApiService.AppClasses.Extensions
{
    public static class UsersExtensions
    {
        public static UserWithMetaData ToUserWithMetaData(this Users user)
        {
            return new UserWithMetaData
            {
                UserName = user.User_Name,
                UserId = user.User_Id,
                FirstName = user.First_Name,
                LastName = user.Last_Name,
                userStatus = user.User_Status,
                Email = user.Email,
                userFullName = user.Display_Name,
                ProfilePic = user.Profile_Pic,
                userProfileLinks = user.User_Profile_Links
            };
        }

        public static IEnumerable<UserWithMetaData> ToUserWithMetaData(this List<Users> users)
        {
            return users.Select(s => s.ToUserWithMetaData());
        }
    }
}