using Microsoft.WindowsAzure.ServiceRuntime;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Threading;
using System.Web;
using WebApiService.DTOs.Common;

namespace WebApiService.AppClasses.Helpers
{
    public static class CachedFileHelper
    {
        //readwrite lock for thread safe operation
        private static ReaderWriterLockSlim _readWriteLock = new ReaderWriterLockSlim();

        public static void UpdateCachedFile(UserCreationSupplementalActions userCreationActions)
        {
            string cacheKeyNameForUserDefinedFieldsSummary = $"UserDefinedFieldsSummary~{userCreationActions.dbPointer.ToLower()}.json";
            
            // Set Status to Locked
            _readWriteLock.EnterWriteLock();
            try
            {
                var fileContents = AppHelpers.getFileContentFromTempDirectory(cacheKeyNameForUserDefinedFieldsSummary, "UdfSummary");
                if (!string.IsNullOrEmpty(fileContents))
                {
                    var cachedUdfSummary = JsonConvert.DeserializeObject<UdfSummaryCache>(fileContents);
                    if (cachedUdfSummary != null)
                    {
                        for (int i = 0; i < userCreationActions.userInfoList.Count; i++)
                        {
                            var listFields = userCreationActions.userInfoList[i].userAttributeChangesForCache.Where(l => l.fieldType == "List").ToList();
                            for (int j = 0; j < listFields.Count; j++)
                            {
                                var udf = cachedUdfSummary.OrganizationMetaFields.FirstOrDefault(l => l.fieldId == listFields[j].fieldId);

                                if (udf != null)
                                {
                                    var allowedValues = udf.allowedValues;

                                    var item = allowedValues.FirstOrDefault(l => l.listItemId.ToString() == listFields[j].newFieldValue);
                                    if (item == null)
                                    {
                                        item = new OrganizationMetaFieldListTypeItem
                                        {
                                            listItemId = Convert.ToInt32(listFields[j].newFieldValue),
                                            listItemValue = listFields[j].fieldText,
                                            listItemCondition = "",
                                            isAssignedToUsers = true,
                                            assignedUsersCount = 1
                                        };
                                        allowedValues.Add(item);
                                        udf.values.Add(listFields[j].fieldText);
                                    }
                                    else
                                    {
                                        item.assignedUsersCount += 1;
                                        item.isAssignedToUsers = true;

                                    }

                                    var oldItem = allowedValues.FirstOrDefault(l => l.listItemId.ToString() == listFields[j].initialFieldValue);
                                    if (oldItem != null && listFields[j].newFieldValue != listFields[j].initialFieldValue)
                                    {
                                        oldItem.assignedUsersCount -= 1;
                                        if (oldItem.assignedUsersCount == 0)
                                        {
                                            oldItem.isAssignedToUsers = false;
                                            udf.values.Remove(listFields[j].fieldText);
                                        }
                                    }
                                }
                            }
                        }
                        AppHelpers.writeFileContentToTempDirectory(cacheKeyNameForUserDefinedFieldsSummary, JsonConvert.SerializeObject(cachedUdfSummary), "UdfSummary");
                    }
                }
            }
            finally
            {
                // Release lock
                _readWriteLock.ExitWriteLock();
            }
        }
    }
}