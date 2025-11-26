namespace WebApiService.AppClasses.Enums
{
    /// <summary>
    /// Defines error codes for various QR scanner validation failures.
    /// </summary>
    public enum QRScannerErrorCodes
    {
        /// <summary>
        /// The scanned QR code is associated with an invalid location.
        /// </summary>
        DZ_QR_001,

        /// <summary>
        /// The audience batch referenced in the QR code is invalid.
        /// </summary>
        DZ_QR_002,

        /// <summary>
        /// The batch session linked to the QR code is invalid.
        /// </summary>
        DZ_QR_003,

        /// <summary>
        /// The batch or session has not yet started.
        /// </summary>
        DZ_QR_004,

        /// <summary>
        /// The QR code has expired.
        /// </summary>
        DZ_QR_005
    }
}
