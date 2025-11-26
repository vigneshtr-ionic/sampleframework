using System.Collections.Generic;

namespace WebApiService.DTOs.LiveAPI
{
    public class ParticipantSessions
    {
        public LiveSessionParticipant participant;
        public List<int> sessionIds;
    }
}