class ShareHelper{
    static ShareInLinkedIn = (imageUrl, name = "", organizationName = "disprz-platform", issueYear= null, issueMonth= null, expirationYear= null, expirationMonth= null, certId= new Date().valueOf()) => {
        const shareParams = {
            name,
            organizationName,
            issueYear,
            issueMonth,
            expirationYear,
            expirationMonth,
            certId,
            certUrl: imageUrl
        };
        const shareUrl = new URL("https://www.linkedin.com/profile/add");
        shareUrl.search = new URLSearchParams(shareParams).toString();
        window.open(shareUrl, '_blank');
    }
}
export default ShareHelper;
