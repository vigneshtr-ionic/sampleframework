using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using WebApiService.DTOs.Corporate;

namespace WebApiService.AppClasses.Observables
{
    interface ICertificate
    {
        /// <summary>
        /// Generates a certificate stream for a given certificate configuration
        /// </summary>
        /// <param name="certificateDesignConfiguration"></param>
        /// <param name="certificateDesign"></param>
        /// <param name="dbPointer"></param>
        /// <returns>Stream</returns>
        Stream generateCertificateForADesignConfiguration(CertificateDesignConfiguration certificateDesignConfiguration, CertificateDesign certificateDesign, string dbPointer);
    }
}
