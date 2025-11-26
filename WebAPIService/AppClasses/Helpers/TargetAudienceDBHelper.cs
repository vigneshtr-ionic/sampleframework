using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DbModels;
using WebApiService.DTOs.Corporate;

namespace WebApiService.AppClasses.Helpers
{
    public class TargetAudienceDBHelper
    {
        public static List<EntityTargetAudience> getTargetAudienceCriteriaForEntities(Skilltron_ClientConnection Db, 
            List<int> contextIds, int contextType)
        {
            var result = (from e in Db.Entity_User_Defined_Field_Associations
                          where e.Context_Type == contextType
                          select e);

            if (contextIds != null && contextIds.Any())
            {
                result = result.Where(r => contextIds.Contains(r.Context_Id));
            }

            var targetAudienceCriteriaForEntities = result.GroupBy(r => new { r.Context_Id, r.Context_Type })
                .Select(r => new EntityTargetAudience
                {
                    contextId = r.Key.Context_Id,
                    contextType = r.Key.Context_Id,
                    udfAssociations = r.Select(entry => new UserDefinedFieldListItem
                    {
                        fieldId = entry.Field_Id,
                        listItemId = entry.List_Item_Id
                    }).ToList()
                }).ToList();

            return targetAudienceCriteriaForEntities;
        }

        // This method DOES NOT call Db.SaveChangess()
        public static void deleteTargetAudienceCriteria(Skilltron_ClientConnection Db, int contextId, int contextType)
        {
            var targetAudienceCriteria = (from e in Db.Entity_User_Defined_Field_Associations
                                          where e.Context_Type == contextType && e.Context_Id == contextId
                                          select e).ToList();
            if (targetAudienceCriteria.Any()) {
                Db.Entity_User_Defined_Field_Associations.RemoveRange(targetAudienceCriteria);
            }
        }

        // This method DOES NOT call Db.SaveChangess()
        public static void updateTargetAudienceCriteria(Skilltron_ClientConnection Db, int contextId, int contextType, 
            List<UserDefinedFieldListItem> udfAssociations)
        {
            var existingUdfAssociations = (from e in Db.Entity_User_Defined_Field_Associations
                                           where e.Context_Type == contextType && e.Context_Id == contextId
                                           select e).ToList();
            if (existingUdfAssociations.Any())
            {
                var udfListItemIdsToSave = udfAssociations.Select(a => a.listItemId).ToList();
                var associationsToRemove = existingUdfAssociations.Where(a => !udfListItemIdsToSave.Contains(a.List_Item_Id)).ToList();
                if (associationsToRemove.Any())
                {
                    Db.Entity_User_Defined_Field_Associations.RemoveRange(associationsToRemove);
                }
            }
            foreach (var item in udfAssociations)
            {
                /*if (item.listItemId == 0)
                {
                    var mappingsToRemove = existingUdfAssociations.Where(mapping => mapping.Field_Id == item.fieldId).ToList();
                    Db.Entity_User_Defined_Field_Associations.RemoveRange(mappingsToRemove);
                }*/
                var itemToUpdate = existingUdfAssociations
                    .FirstOrDefault(a => a.Field_Id == item.fieldId && a.List_Item_Id == item.listItemId);
                if (itemToUpdate != null)
                {
                    /*if (item.listItemId == 0)
                    {
                        Db.Module_User_Defined_Field_Associations.Remove(itemToUpdate);
                    }*/
                    //itemToUpdate.List_Item_Id = item.listItemId;
                    itemToUpdate.Updated_On = DateTime.UtcNow;
                }
                else
                {
                    if (item.listItemId != 0)
                    {
                        var newMapping = Db.Entity_User_Defined_Field_Associations.Create();
                        newMapping.Field_Id = item.fieldId;
                        newMapping.Context_Id = contextId;
                        newMapping.Context_Type = contextType;
                        newMapping.List_Item_Id = item.listItemId;
                        newMapping.Updated_On = DateTime.UtcNow;
                        Db.Entity_User_Defined_Field_Associations.Add(newMapping);
                    }
                }
            }
        }
    }
}