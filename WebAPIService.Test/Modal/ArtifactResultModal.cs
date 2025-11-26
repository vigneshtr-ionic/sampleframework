using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using WebApiService.DTOs.Corporate;

namespace WebAPIService.Test.ArtifactResultModal
{
    public class ArtifactResult
    {
        public List<Artifact> results { get; set; } = new List<Artifact>();
        public int count { get; set; }
    }
}
