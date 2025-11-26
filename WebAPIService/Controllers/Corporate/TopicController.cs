using System;
using System.Linq;
using System.Web.Http.Description;
using System.Web.Mvc;
using WebApiService.AppClasses.Authentication;
using WebApiService.Controllers.Common;
using WebApiService.DTOs;
using WebApiService.DTOs.Corporate;

namespace WebApiService.Controllers.Corporate
{
    [ApiExplorerSettings(IgnoreApi = true)]
    [SkilltronAuthFilter]
    public class TopicController : AppApiController
    {
        [HttpPost, Route("api/topic/create")]
        public int create(Topic topicEntity)
        {
            int topicLevel = 0;
            var parentTopic = Db.Skill_Topics.Where(t => t.Topic_Id == topicEntity.parentId).ToList();

            if (parentTopic.Count > 0)
            {
                topicLevel = parentTopic[0].Topic_Level + 1;
            }

            var topic = Db.Skill_Topics.Create();
            topic.Topic_Level = topicLevel;
            topic.Skill_ID = topicEntity.skillId;
            topic.Sort_Order = topicEntity.Sort_Order;
            topic.Topic_Parent_ID = topicEntity.parentId;
            topic.Topic_Name = topicEntity.name;
            topic.Updated_On = DateTime.UtcNow;
            Db.Skill_Topics.Add(topic);
            Db.SaveChanges();
            return topic.Topic_Id;

        }

    }
}