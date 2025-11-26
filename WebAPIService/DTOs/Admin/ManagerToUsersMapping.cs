using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Admin
{
    public class ManagerToUsersMapping
    {
        public int ManagerId { get; set; }
        public int ManagerTypeId { get; set; }
        public string ReporteesWithOnlyThisManagerOrIncomingManager { get; set; }
    }
}