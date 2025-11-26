using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.K12
{
    public class EndOfClassEmailModel
    {
        public EndOfClassEmailModel()
        {
            participants = new List<ParticipantModel>();
            chatMessages = new List<ChatMessage>();
        }
        public string clientName { get; set; }

        public string courseName { get; set; }

        public string lessonName { get; set; }

        public DateTime sessionDate { get; set; }
        public double totalDuration { get; set; }

        public List<SessionTimeDetails> sessionTimeDetails { get; set; } = new List<SessionTimeDetails>();

        public string batchName { get; set; }

        public string instructorFirstName { get; set; }

        public string instructorLastName { get; set; }

        public int noOfChatMessages { get; set; }

        public int noOfParticipants { get; set; }

        public double averageParticipationTime { get; set; }

        public int activeParticipants { get; set; }
        public int mostlyActiveParticipants { get; set; }
        public int mostlyInactiveParticipants { get; set; }
        public int inactiveParticipants { get; set; }

        public List<ParticipantModel> participants { get; set; }

        public List<ChatMessage> chatMessages { get; set; }
        public string skillName { get; set; }
        public string moduleName { get; set; }

    }
    public class SessionTimeDetails
    {
        public DateTime startTime { get; set; }
        public DateTime endTime { get; set; }
    }
    public class ParticipantModel
    {
        public ParticipantModel()
        {
            participantLog = new List<ParticipantLog>();
        }
        public int userId { get; set; }

        public string firstName { get; set; }
        public string lastName { get; set; }
        public string userName { get; set; }
        public double duration { get; set; }

        public List<ParticipantLog> participantLog { get; set; }
    }

    public class ParticipantLog
    {
        public DateTime startTime { get; set; }
        public DateTime endTime { get; set; }
    }

    public class ChatMessage
    {
        public string author { get; set; }
        public string message { get; set; }
        public DateTime timeStamp { get; set; }
    }
}