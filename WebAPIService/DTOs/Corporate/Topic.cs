using System;

namespace WebApiService.DTOs.Corporate
{
    [Serializable]
    public class Topic
    {
        public int skillId { get; set; }
        public int topicId { get; set; }
        public string name { get; set; }
        public int level { get; set; }
        public int parentId { get; set; }
        public int Sort_Order { get; set; }
        public int activityCount { get; set; }
    }
}