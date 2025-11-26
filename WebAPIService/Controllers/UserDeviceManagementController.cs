using System;
using System.Collections.Generic;
using System.Linq;
using System.Web.Http;
using WebApiService.AppClasses.Authentication;
using WebApiService.AppClasses.Authorization.Admin;
using WebApiService.Controllers.Common;
using WebApiService.DbModels;
using WebApiService.DTOs.Admin.UserDeviceManagement;
using WebApiService.AppClasses.Authorization;
using WebApiService.AppClasses.Helpers;
using WebApiService.AppClasses.Extensions;
using System.Data.Entity.Migrations;
using WebApiService.AppClasses.Authorization.User;
using WebApiService.Models;
using DisprzCommonLibrary.Extensions;
using Dapper;
using System.Data;
using System.Data.SqlClient;
using WebApiService.AppClasses.Helpers.TypeHandler;

namespace WebApiService.Controllers
{
  [SkilltronAuthFilter]
  public class UserDeviceManagementController : AppApiController
  {
    [IsManageUserDevicesAccessEnabled]
    [HttpPost, Route("api/userdevices/createDeviceRestrictionForUsers")]
    public List<UserDeviceConfiguration> createDeviceRestrictionForUsers(List<UserDeviceConfiguration> userDeviceModelList)
    {
            var userIds = new List<int>();
            var createdEntities = new List<User_Restricted_Devices>();
            foreach (var userDeviceConfig in userDeviceModelList)
            {
                // Create each DB entity adn add tp DB Collection
                var restrictedDevice = Db.User_Restricted_Devices.Create();
                restrictedDevice.User_Id = userDeviceConfig.userId;
                restrictedDevice.Updated_On = DateTime.UtcNow;
                Db.User_Restricted_Devices.Add(restrictedDevice);
                createdEntities.Add(restrictedDevice); // And Add to createdEntities
                userIds.Add(userDeviceConfig.userId);                
            }
            Db.SaveChanges();

            var usersInfo = (from user in Db.Users
                             where userIds.Contains(user.User_Id)
                             select new {
                                 userId = user.User_Id,
                                 userName = user.User_Name,
                                 userFullName = user.Display_Name
                             }).ToList();

            // For each iteration assign userDeviceModelList[i].deviceRestId = deviceRestId of equivalent DB entity 
            for (var deviceIndex = 0; deviceIndex < userDeviceModelList.Count; deviceIndex++)
            {
                var userDeviceConfig = userDeviceModelList[deviceIndex];
                userDeviceConfig.restrictedDevices.Add(new RestrictedDevice
                {
                    deviceId = createdEntities[deviceIndex].Device_Id,
                    deviceRestrictionId = createdEntities[deviceIndex].Device_Restriction_Id
                });

                var userInfo = usersInfo.FirstOrDefault(u => u.userId == userDeviceConfig.userId);
                userDeviceConfig.userName = userInfo.userName;
                userDeviceConfig.userFullName = userInfo.userFullName;
            }

            return userDeviceModelList;
    }

    [IsManageUserDevicesAccessEnabled]
    [HttpGet, Route("api/userdevices/removeUserDeviceRestriction/{deviceRestrictionId}")]
    public bool removeUserDeviceRestriction(int deviceRestrictionId)
    {
      var restrictedDeviceEntry = Db.User_Restricted_Devices.FirstOrDefault(a => a.Device_Restriction_Id == deviceRestrictionId);
      if (restrictedDeviceEntry == null) return false;
      var restrictedDeviceEntryCount = Db.User_Restricted_Devices.Where(s => s.User_Id == restrictedDeviceEntry.User_Id).ToList();
            var deviceType = restrictedDeviceEntry.Device_Type;
            if (restrictedDeviceEntryCount.Count > 1)
            {
                Db.User_Restricted_Devices.Remove(restrictedDeviceEntry);
            }
            else
            {
                restrictedDeviceEntry.Device_Id = null;
                restrictedDeviceEntry.Device_Type = null;
                restrictedDeviceEntry.User_Agent_String = null;
                Db.User_Restricted_Devices.AddOrUpdate(restrictedDeviceEntry);

            }
            Db.SaveChanges();
            var currentUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var deregisteredUser = DBEntityHelper.getLoggedInUser(restrictedDeviceEntry.User_Id, Db);
            var displayName = $"{currentUser.FirstName} {currentUser.LastName}";
            var auditRequest = new
            {
                auditEvent = AuditLogEvents.USERDEVICEDEREGISTRATION.ToString(),
                auditLogInfo = new
                {
                    actionDetail = $"Device {deviceType} for user {deregisteredUser.FirstName} {deregisteredUser.LastName} has been de-registered by {displayName}",
                    userId = currentUser.UserId,
                    userName = displayName,
                    deviceType = deviceType
                },
                performedBy = currentUser.UserId,
                performedByName = displayName,
                performedOn = DateTime.UtcNow,
                dbPointer,
                uniqueIdentifier = null as string
            };

            AppHelpers.pushtoAuditLogAsync(auditRequest, dbPointer);


            return true;
    }

    [IsManageUserDevicesAccessEnabled]
    [HttpGet, Route("api/userdevices/removeAllUserDeviceRestrictions/{deviceRestrictedUserId}")]
    public bool removeAllUserDeviceRestrictions(int deviceRestrictedUserId)
    {
        var restrictedDeviceEntry = Db.User_Restricted_Devices.Where(a => a.User_Id == deviceRestrictedUserId).ToList();
        Db.User_Restricted_Devices.RemoveRange(restrictedDeviceEntry);
        Db.SaveChanges();
        if (restrictedDeviceEntry.Any())
        {  
            var currentUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var deregisteredUser = DBEntityHelper.getLoggedInUser(deviceRestrictedUserId, Db);
            var displayName = $"{currentUser.FirstName} {currentUser.LastName}";
            var currentTime = DateTime.UtcNow;
            foreach (var restrictedDevices in restrictedDeviceEntry)
            {
                if (!string.IsNullOrWhiteSpace(restrictedDevices.Device_Type))
                {
                    var auditRequest = new
                    {
                        auditEvent = AuditLogEvents.USERDEVICEDEREGISTRATION.ToString(),
                        auditLogInfo = new
                        {
                            actionDetail = $"Device {restrictedDevices.Device_Type} for user {deregisteredUser.FirstName} {deregisteredUser.LastName} has been de-registered by {displayName}",
                            userId = currentUser.UserId,
                            userName = displayName,
                            deviceType = restrictedDevices.Device_Type,
                        },
                        performedBy = currentUser.UserId,
                        performedByName = displayName,
                        performedOn = currentTime,
                        dbPointer,
                        uniqueIdentifier = null as string
                    };

                    AppHelpers.pushtoAuditLogAsync(auditRequest, dbPointer);
                }
            }
        }
        return true;
    }

        [IsManageUserDevicesAccessEnabled]
        [HttpPost, Route("api/userdevices/getAllDeviceRestrictions")]
        public dynamic getAllDeviceRestrictions()
        {
            int limit = int.TryParse(Request.GetQueryString("limit"), out limit) ? limit : 20;
            int offset = int.TryParse(Request.GetQueryString("offset"), out offset) ? offset : 0;
            var firstName = Request.GetQueryString("firstName", "").ToLower();
            var lastName = Request.GetQueryString("lastName", "").ToLower();
            var email = Request.GetQueryString("email", "").ToLower();
            var filteredUserId = Request.GetQueryString("userId", "").ToLower();
            var isColumnEncryptionEnabled = DBEntityHelper.isColumnEncryptionEnabled(Db);
            int totalCount = 0;
            var isUserNameEncoded = DBEntityHelper.isUserNameEncoded(dbPointer);
            if (isUserNameEncoded)
            {
                filteredUserId = filteredUserId.ToLower().Encode();
            }
            List<UserDeviceConfiguration> userRestrictedDevices = new List<UserDeviceConfiguration>();

            string sqlQuery = "";
            if (isColumnEncryptionEnabled)
            {
                sqlQuery = @"GetUserResctrictedDevicesForEncryptedDB";
            }
            else
            {
                sqlQuery = @"GetUserResctrictedDevices";
            }
            SqlMapper.AddTypeHandler(new CustomTypeHandler<List<RestrictedDevice>>());
            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("@adminUserId", userId);
                queryParameters.Add("@firstName", string.IsNullOrEmpty(firstName) ? null : firstName, dbType: DbType.String, size: 100);
                queryParameters.Add("@lastName", string.IsNullOrEmpty(lastName) ? null : lastName, dbType: DbType.String, size: 100);
                queryParameters.Add("@email", string.IsNullOrEmpty(email) ? null : email, dbType: DbType.String, size: 150);
                queryParameters.Add("@userName", string.IsNullOrEmpty(filteredUserId) ? null : filteredUserId, dbType: DbType.String, size: 150);
                queryParameters.Add("@offset", offset);
                queryParameters.Add("@limit", limit);
                queryParameters.Add("@totalCount", dbType: DbType.Int32, direction: ParameterDirection.Output);
                userRestrictedDevices = sqlConnection.Query<UserDeviceConfiguration>(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).ToList();
                totalCount = queryParameters.Get<int>("@totalCount");
            }
            if (userRestrictedDevices != null && userRestrictedDevices.Count > 0 && isUserNameEncoded)
            {
                userRestrictedDevices.Decode(obj => obj.userName);
            }
            return new
            {
                userRestrictedDevices,
                totalCount
            };
        }
  }
}
