#region Request
using System;
using WebApiService.DTOs.Corporate;

public class LiveSessionToEntityModAudiReq
{
    public int entityID { get; set; }
    public int userId { get; set; }
    public string audienceMetadata { get; set; }
    public bool? isComplete { get; set; }
    public DateTime? completedOn { get; set; }
    public int? participantDuration { get; set; }
}
public class LiveSessionToEntityMappingsRequest
{
    public int entityId { get; set; }
    public int entityType { get; set; }
    public string liveSessionProviderId { get; set; }
    public int liveSessionProviderType { get; set; }
    public string mappingMetaData { get; set; }
}
#endregion Request 
#region Response
public class LiveSessionToEntityMappingsResponse
{
    public int entityId { get; set; }
    public int entityType { get; set; }
    public string liveSessionProviderId { get; set; }
    public int liveSessionProviderType { get; set; }
    public string mappingMetaData { get; set; }
    public DateTime createdOn { get; set; }
    public DateTime updatedOn { get; set; }
}

public class LiveSessionToEntityModAudiResponse
{
    public int entityID { get; set; }
    public int userId { get; set; }
    public string audienceMetadata { get; set; }
    public bool? isComplete { get; set; }
    public DateTime? completedOn { get; set; }
    public int? participantDuration { get; set; }
    public DateTime createdOn { get; set; }
    public DateTime updatedOn { get; set; }
}
#endregion Response 
public class EntityMetaData : ModuleMetaData
{
    public string entitySessionName { get; set; }
}