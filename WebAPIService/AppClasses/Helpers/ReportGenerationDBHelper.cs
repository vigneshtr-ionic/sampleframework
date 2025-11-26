using DisprzCommonLibrary.Models.Enums;
using System;
using System.Data.Entity;
using System.Linq;
using WebApiService.DbModels;
using WebApiService.DTOs.Admin.Analytics;
using WebApiService.Models.UserSession;

namespace WebApiService.AppClasses.Helpers
{
    public class ReportGenerationDBHelper
    {
        public static dynamic getActiveUsersWithRolesForAnalytics(UserUsageAnalyticsRequest request, Skilltron_ClientConnection Db, int userId)
        {
            int limit = request.limit;
            int offset = request.offset;
            var sortBy = request.sortBy;
            var order = request.order;
            var sortVal = sortBy.Length > 0 ? sortBy.Last() : String.Empty;
            var startTime = request.startTime;
            var endTime = request.endTime;
            var executionStartTime = DateTime.Now;
            var userDefinedFields = (from umd in Db.Organisation_Meta_Data_Definitions
                                     select new
                                     {
                                         fieldId = umd.Field_ID,
                                         fieldName = umd.Field_Name,
                                         fieldType = umd.Field_Type
                                     }).ToList();
            var query = (from userSession in Db.getAdminRestrictedUserSessions(userId)
                         where userSession.Login_Time >= startTime && userSession.Logout_Time <= endTime
                         join umd in Db.User_Meta_Data on userSession.User_Id equals umd.User_Id
                         join omdd in Db.Organisation_Meta_Data_Definitions on umd.Field_Id equals omdd.Field_ID
                         join udf in Db.User_Defined_Fields_List_Master on new { id = umd.Field_Id, value = umd.Field_Value } equals new { id = udf.Field_Id, value = udf.List_Item_Id.ToString() }
                         into udfFields
                         join mapping in Db.Skill_Users_Mapping on userSession.User_Id equals mapping.User_Id into skillUsers
                         from udflist in udfFields.DefaultIfEmpty()
                         group new { umd, omdd, udfFields }
                         by new { userSession.Users } into userAnalytics
                         select new
                         {
                             roleName = userAnalytics.Key.Users.Skill_Users_Mapping.Select(m => m.Skill_User_Role_Name).Distinct(),
                             userId = userAnalytics.Key.Users.User_Id,
                             userName = userAnalytics.Key.Users.User_Name,
                             firstName = userAnalytics.Key.Users.First_Name,
                             lastName = userAnalytics.Key.Users.Last_Name,
                             userStatus = userAnalytics.Key.Users.User_Status == (int)UserStatus.INACTIVE ?
                                  "Inactive" : (
                                       userAnalytics.Key.Users.User_Status == (int)UserStatus.LOCKED ?
                                       "Locked" : (
                                           userAnalytics.Key.Users.User_Status == (int)UserStatus.GUEST ?
                                           "Guest" : "Active"
                                        )
                                  ),
                             timeSpent = userAnalytics.Key.Users.User_Sessions
                                            .Where(u=>u.Login_Time >= startTime && u.Logout_Time <= endTime)
                                            .Select(a => DbFunctions.DiffMinutes(a.Login_Time, a.Logout_Time)).Sum(a=>a.Value),
                             userDefinedFields = userAnalytics.Select(u => new
                             {
                                 fieldId = u.omdd.Field_ID,
                                 fieldType = u.omdd.Field_Type,
                                 fieldValue = u.omdd.Field_Type.Equals("list", StringComparison.OrdinalIgnoreCase)
                                       ? u.udfFields.FirstOrDefault().List_Item_Value
                                       : u.umd.Field_Value
                             }).Distinct(),
                             orderByUDFField = userAnalytics
                               .Where(u => u.omdd.Field_ID.ToString() == sortVal)
                               .Select(u =>
                                   u.omdd.Field_Type.Equals("list", StringComparison.OrdinalIgnoreCase)
                                       ? u.udfFields.FirstOrDefault().List_Item_Value
                                       : u.umd.Field_Value
                               ).FirstOrDefault()

                         });

            var isAsc = order.Equals("asc", StringComparison.OrdinalIgnoreCase);
            //sort by columns
            switch (sortBy.First())
            {
                case "udf":
                    query = isAsc ? query.OrderBy(d => d.orderByUDFField)
                                  : query.OrderByDescending(d => d.orderByUDFField);
                    break;
                case "rolename":
                    query = isAsc ? query.OrderBy(d => d.roleName.FirstOrDefault())
                                  : query.OrderByDescending(d => d.roleName.FirstOrDefault());
                    break;
                case "username":
                    query = isAsc ? query.OrderBy(d => d.userName)
                                  : query.OrderByDescending(d => d.userName);
                    break;
                case "timespent":
                    query = isAsc ? query.OrderBy(d => d.timeSpent)
                                  : query.OrderByDescending(d => d.timeSpent);
                    break;
                case "userstatus":
                    query = isAsc ? query.OrderBy(d => d.userStatus)
                                  : query.OrderByDescending(d => d.userStatus);
                    break;
                case "userfullname":
                default:
                    query = isAsc ? query.OrderBy(d => d.firstName).ThenBy(d => d.lastName)
                                  : query.OrderByDescending(d => d.firstName).ThenByDescending(d => d.lastName);
                    break;
            }

            var filteredResultCount = query.Count();

            if (offset > 0)
            {
                query = query.Skip(offset);
            }
            if (limit > 0)
            {
                query = query.Take(limit);
            }

            var queryResult = query.ToList();
            var results = queryResult.Select(r => new
            {
                roleName = string.Join(",", r.roleName.ToArray()),
                r.userId,
                r.userName,
                r.timeSpent,
                userFullName = $"{r.firstName} {r.lastName}",
                r.userStatus,
                r.userDefinedFields
            }).ToList();

            return new
            {
                results,
                filteredResultCount,
                userDefinedFields,
                pageInfo = new { limit, offset },
                executionTime = (DateTime.Now - executionStartTime).TotalSeconds
            };

        }
    }

}

