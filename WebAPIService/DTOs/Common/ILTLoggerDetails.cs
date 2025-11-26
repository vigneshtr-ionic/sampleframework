using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Common
{
    public class ILTLoggerDetails
    {
        public int UserId { get; set; }
        public bool isAwardLeardBoardMethodExecuted { get; set; }
        public bool isCheckTimeSpendMethodExecuted { get; set; }
        public bool isCertificateIssuedMethodExecuted { get; set; }
        public float totalCumilativeTimeSpent { get; set; }

    }
}