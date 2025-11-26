using Aspose.Pdf.Operators;
using DisprzCommonLibrary.Models.Enums;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using System.Web;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.DbModels;
using WebApiService.DTOs.Corporate;
using WebApiService.Models.UserSession;

namespace WebApiService.AppClasses.Observables
{
    public class AzureIndexerActions : IModuleEvents, IUserEvents
    {
        public static void updateAzureIndexer(string dbPointer, IEnumerable<int> moduleIds, bool isDelete = false)
        {
        try
            {
                var newModuleIds = new List<int>();
                var updatingModuleIds = new List<int>();
                var azureIndexUpdateKey = RedisHelper.getItem($"updatingazureindexfor_{dbPointer}");
                if (azureIndexUpdateKey != null)
                {
                     updatingModuleIds = JsonConvert.DeserializeObject<List<int>>(azureIndexUpdateKey);
                    var commonModuleIds = updatingModuleIds.Intersect(moduleIds);
                    var moduleRef = moduleIds.ToList();
                    moduleRef.RemoveAll(x => commonModuleIds.Contains(x));
                    newModuleIds = moduleRef.ToList();
                    updatingModuleIds.AddRange(newModuleIds);
                    RedisHelper.saveItem($"updatingazureindexfor_{dbPointer}", JsonConvert.SerializeObject(updatingModuleIds));

                }
                else
                {
                    newModuleIds.AddRange(moduleIds);
                    updatingModuleIds.AddRange(moduleIds);
                    RedisHelper.saveItem($"updatingazureindexfor_{dbPointer}", JsonConvert.SerializeObject(newModuleIds));
                }
                if (newModuleIds.Any())
                {
                    var Db = new Skilltron_ClientConnection(dbPointer);

                    var setting = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.NLP_SEARCH_CONFIGURATION,Db);
                    if (string.IsNullOrWhiteSpace(setting?.Setting_Value))
                    {
                        return;
                    } 
                    string settingvalue = setting.Setting_Value;
                    var modules = Db.Modules_View
                        .Where(m => newModuleIds.Contains(m.Module_Id))
                        .ToList();
                    if (modules.Count > 0)
                    {
                        LogHelper.logInfo($"updatingazureindexfor_{dbPointer}", new
                        {
                            newModuleIds
                        });
                        var searchSetting = JsonConvert.DeserializeObject<AzureSearchSettings>(settingvalue);

                        var indexOperations = modules
                            .Select(m => new AzureIndexOperationModel() {
                                AzureIndexDocument = new AzureIndexModel(m),
                                OpertaionType = isDelete ? AzureIndexOpertaionTypes.DELETE : AzureIndexOpertaionTypes.UPLOAD
                            })
                            .ToList();
                    
                        if (indexOperations.Count > 0)
                        {
                            AzureSearchHelper.BulkIndex(indexOperations, searchSetting);
                        }
                    }
                    var filteredModuleIds = updatingModuleIds.Except(newModuleIds).ToList();
                    RedisHelper.saveItem($"updatingazureindexfor_{dbPointer}", JsonConvert.SerializeObject(filteredModuleIds));
                }
            }
            catch (Exception ex)
            {
                LogHelper.logInfo("Indexer Modification", new
                {
                    exception = ex.ToString() ,
                    whichOne = "Error while updating indexer"
                });
            }
        }

        public void onModuleCreate(string dbPointer, int moduleId)
        {
            try
            {
                updateAzureIndexer(dbPointer, new List<int> { moduleId });
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in AzureIndexerActions.onModuleCreate", ex, new { moduleId}, dbPointer);
            }
        }

        public void onModuleDelete(string dbPointer, int moduleId)
        {
            return;
            //Implementation not needed here
        }

        public void onModuleMove(string dbPointer, int moduleId)
        {
            try 
            { 
                updateAzureIndexer(dbPointer, new List<int> { moduleId });
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in AzureIndexerActions.onModuleMove", ex, new { moduleId }, dbPointer);
            }
        }

        public void onModuleUpdate(string dbPointer, int moduleId)
        {
            try 
            { 
                updateAzureIndexer(dbPointer, new List<int> { moduleId });
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in AzureIndexerActions.onModuleUpdate", ex, new { moduleId }, dbPointer);
            }
        }

        public void onBeforeModuleDelete(string dbPointer, int moduleId)
        {
            try 
            { 
                updateAzureIndexer(dbPointer, new List<int> { moduleId }, true);
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in AzureIndexerActions.onBeforeModuleDelete", ex, new { moduleId }, dbPointer);
            }
        }

        public void onBeforeModuleBulkDelete(string dbPointer, IEnumerable<int> moduleIds)
        {
            try 
            { 
                updateAzureIndexer(dbPointer, moduleIds, true);
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in AzureIndexerActions.onBeforeModuleBulkDelete", ex, new { moduleIds }, dbPointer);
            }
        }

        public Task onModuleEnroll(int userId, string dbPointer, int moduleId, ModuleTypes moduleType, object eventData)
        {
            try
            {
                updateAzureIndexer(dbPointer, new List<int> { moduleId });
                return Task.CompletedTask;
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in AzureIndexerActions.onModuleEnroll", ex, new { moduleId }, dbPointer);
                return Task.FromException(ex);
            }
        }

        public async Task onModuleUnEnroll(int userId, string dbPointer, int moduleId, ModuleTypes moduleType, object eventData)
        {
            
        }

        public void onModuleView(int userId, string dbPointer, int moduleId, ModuleTypes moduleType, object eventData)
        {
            return;
            //Implementation not needed here
        }

        public async Task onModuleComplete(int userId, string dbPointer, int moduleId, ModuleTypes moduleType, object eventData)
        {
            return;
            //Implementation not needed here
        }

        public void onArtifactView(int userId, string dbPointer, object eventData)
        {
            return;
            //Implementation not needed here
        }

        public async Task onArtifactComplete(int userId, string dbPointer, string artifactId, object eventData)
        {
            return;
            //Implementation not needed here
        }

        public void onModuleBulkUpdate(string dbPointer, IEnumerable<int> moduleIds)
        {
            try { 
            updateAzureIndexer(dbPointer, moduleIds);
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in AzureIndexerActions.onBeforeModuleBulkDelete", ex, new { moduleIds }, dbPointer);
            }
        }

        public Task onModuleProgress(int userId, string dbPointer, int moduleId, ModuleTypes moduleType, object eventData)
        {
            return Task.CompletedTask;
        }
    }
}