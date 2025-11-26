namespace WebApiService.DTOs.Common
{
    /// <summary>
    /// DTO for Customer License Detail
    /// </summary>
    public class CustomerLicenseDetail
    {
        /// <summary>
        /// License type 
        /// </summary>
        public string LicenseType { get; set; }
        /// <summary>
        /// Number of License Procured for the license type
        /// </summary>
        public int LicenseProcured { get; set; }
        /// <summary>
        /// Number of license consumed for the license type
        /// </summary>
        public int LicenseConsumed { get; set; }
        /// <summary>
        /// Checks if license is exhaused or not
        /// </summary>
        /// <returns>True if license is exhaused, otherwise False</returns>
        public bool isLicenseExhausted()
        {
            return LicenseConsumed == LicenseProcured;
        }
    }
}