
const _getErrorMessages = () => ({
    "DIS_Certificate_001": S.getLocaleText("admin.certificatesView.templateNameAlreadyExists"),
    "DIS_Certificate_002": S.getLocaleText("admin.certificatesView.templateNameLimitExceeded"),
})

module.exports = {
    getErrorMessages: _getErrorMessages
}