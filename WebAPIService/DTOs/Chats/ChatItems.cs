using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Chats
{
    public class ChatItems : ChatContactItem
    {
        public bool isTeam { get; set; }

        public List<ChatContactItem> members = new List<ChatContactItem>();
    }

    public class ChatContactItem
    {
        public string name { get; set; }
        public int itemId { get; set; }
        public string userName { get; set; }
        public string profilePic { get; set; }
        public int memberStatus { get; set; }
        public bool isDisabled { get; set; }
    }
}