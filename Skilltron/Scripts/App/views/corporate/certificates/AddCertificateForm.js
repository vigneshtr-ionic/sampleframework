import FileSelector from "../../../components/inputcontrols/FileSelector";
import FileSelectionHelper from "../../../helpers/FileSelectionHelper";
import DatePicker from "../../../components/disprz-components/DatePicker";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.certificates");

SkilltronUI.view.corporate.certificates.AddCertificateForm = React.createClass({
    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        ctrCls: React.PropTypes.string,
        onFormClose: React.PropTypes.func,
        showUserSelect: React.PropTypes.bool,
        onSaveCertificate: React.PropTypes.func,
        editData: React.PropTypes.object,
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onFormClose: Utils.emptyFn,
            showUserSelect: false,
            onSaveCertificate: Utils.emptyFn,
            editData: null,
        };
    },

    getInitialState: function () {
        this.resumableRef = null;
        this.fileSelector = null;
        return {
            issuingAuthoritySearchText: "",
            accreditationSearchText: "",
            issuingAuthority: null,
            accreditation: null,
            certificateImage: null,
            accreditationTags: [],
            issuingAuthorityTags: [],
            issuedOn: moment(),
            validUntil: null,
            selectedUsers: [],
            certificateImageUrl: "",
            isImageSelected: true,
        };
    },

    componentDidMount: function () {
        this.getTagsForCertificates();
        this.checkPropsAndSetEditData();
    },

    checkPropsAndSetEditData: function () {
        if (this.props.editData) {
            const {
                issuingAuthority,
                courseAccreditationName,
                certificateImageUrl,
                issuedOn,
                validUntil,
                userId,
                userName
            } = this.props.editData;
            var issuingAuthorityLabel =
                issuingAuthority ===
                    Skilltron.model.UserCertificate.DisprzAuthorityId
                        ? this.props.user.getUserCertificateIssuingAuthority()
                        : issuingAuthority;
            this.setState({
                issuingAuthority: {
                    value: issuingAuthority,
                    label: issuingAuthorityLabel,
                },
                accreditation: {
                    value: courseAccreditationName,
                    label: courseAccreditationName,
                },
                certificateImageUrl: certificateImageUrl,
                issuedOn: moment(issuedOn),
                validUntil: validUntil ? moment(validUntil) : null,
                selectedUsers:[{
                    userId: userId,
                    userName: userName
                }]
            });
        }
    },

    renderAddCertificateLabel() {
        const allowedFileTypes = this.props.user.getAllowedCertificateFormats();
        const containsPDF = allowedFileTypes.includes("pdf");
        const containsJPG = allowedFileTypes.includes("jpeg") || allowedFileTypes.includes("jpg");

        if (containsPDF && containsJPG) {
            return S.getLocaleText("learnerCertificates.addCertificateForm.uploadImageOrPDF");
        } else if (containsPDF) {
            return S.getLocaleText("learnerCertificates.addCertificateForm.uploadPdf");
        } else if (containsJPG) {
            return S.getLocaleText("learnerCertificates.addCertificateForm.uploadImage");
        } else {
            return S.getLocaleText("learnerCertificates.addCertificateForm.uploadImageOrPDF");
        }
    },

    render: function () {
        return (
            <div className={`add-certificate-form-ctr ${this.props.ctrCls}`}>
                {this.props.showUserSelect && this.renderUserSelectionButtonWithUsers()}
                {this.renderFieldWithLabel(
                    S.getLocaleText("learnerCertificates.addCertificateForm.certificateAuthority"),
                    <Creatable
                        className={"selector certificate-issuing-authority certificate-creation"}
                        placeholder={""}
                        clearable={true}
                        searchable={true}
                        ignoreCase={true}
                        value={this.state.issuingAuthority}
                        onNewOptionClick={this.addNewIssuingAuthority}
                        onChange={this.selectIssuingAuthority}
                        backspaceToRemoveMessage={""}
                        scrollMenuIntoView={false}
                        multi={false}
                        options={this.getIssuingAuthorityOptions()}
                    />,
                    true
                )}
                {this.renderFieldWithLabel(
                    S.getLocaleText("learnerCertificates.addCertificateForm.accreditation"),
                    <Creatable
                        className={"selector accreditation certificate-creation"}
                        placeholder={""}
                        clearable={true}
                        searchable={true}
                        ignoreCase={true}
                        value={this.state.accreditation}
                        onNewOptionClick={this.addNewAccreditation}
                        onChange={this.selectAccreditation}
                        backspaceToRemoveMessage={""}
                        scrollMenuIntoView={false}
                        multi={false}
                        options={this.getAccreditationOptions()}
                    />,
                    true
                )}
                <FileSelector
                    ref={(ref) => (this.fileSelector = ref)}
                    label={this.renderAddCertificateLabel()}
                    onReady={this.setCertificateImage}
                    includeRecommendations={false}
                    autoCropArea={1}
                    onSelectionCancelled={this.removeCertificateImage}
                    onImageError={this.removeCertificateImage}
                    updatedImageUrl={this.state.certificateImageUrl}
                    maxFileSize={2}
                    allowedFileTypes={this.props.user.getAllowedCertificateFormats()}
                    userContext={this.props.userContext}
                    user={this.props.user}
                />
                {this.renderDatesCtr()}
                <div className="buttons-ctr">
                    <AppButton
                        buttonLabel="common.closeButton"
                        clickHandler={this.onFormClose}
                    />
                    <AppButton
                        buttonLabel="common.saveButton"
                        clickHandler={this.uploadImageAndSave}
                        disabled={!this.isFormFilled()}
                    />
                </div>
                {this.state.showUserSelection && this.renderUserSelectionModal()}
                <SkilltronUI.util.ResumableJS
                    ref={(ref) => (this.resumableRef = ref)}
                    onUploadError={this.showMessageOnUploadError}
                    onUploadComplete={(fileInfo)=> this.onFileUploadComplete(fileInfo)}
                    contextType={Skilltron.model.FileProcessing.FileContextTypes.CERTIFICATE_CREATION}
                />
            </div>
        );
    },

    showMessageOnUploadError(error = {}) {
        const fileName = this.state.certificateImage?.name || "";
        this.fileSelector?.setViewAndFileUrl(FileSelectionHelper.FileSelectorView.UPLOAD_VIEW, "", "", {});
        this.resumableRef?.cancel();
        Skilltron.app.AppHelper.hideLoadingMask();
        this.setState({
                certificateImageUrl: "",
                certificateImage: "",
            },() => FileSelectionHelper.showErrorMessage(error?.errorCode, fileName)
        );
    },

    removeCertificateImage: function () {
        this.setState({
            certificateImageUrl: "",
            certificateImage: "",
        });
    },

    addNewIssuingAuthority: function (addedIssuingAuthority) {
        this.setState({
            issuingAuthority: addedIssuingAuthority,
        });
        this.state.issuingAuthorityTags.push(addedIssuingAuthority.value);
    },

    addNewAccreditation: function (addedAccreditation) {
        this.setState({
            accreditation: addedAccreditation,
        });
        this.state.accreditationTags.push(addedAccreditation.value);
    },

    getTagsForCertificates: function () {
        const me = this;
        const getTagsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getAccreditationInformation"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                var tags = JSON.parse(response);
                me.setState({
                    accreditationTags: tags.accreditationTags,
                    issuingAuthorityTags: tags.issuingAuthorityTags,
                });
            },
        });
        getTagsOperation.submitRequest();
    },

    isUserSelected: function () {
        return !this.props.showUserSelect || this.state.selectedUsers.length > 0;
    },

    renderUserSelectionButtonWithUsers: function () {
        const isUserSelected = this.isUserSelected();
        const buttonLabel = isUserSelected
            ? S.getLocaleText("learnerCertificates.addCertificateForm.changeSelection")
            : S.getLocaleText("learnerCertificates.addCertificateForm.selectUser");
        const me = this;
        const selectedUsersRenderer = function () {
            return me.state.selectedUsers.map( (selectedUser) => {
                return (
                    <div key={selectedUser.userName} className="selected-user">
                        {selectedUser.userName}
                    </div>
                );
            });
        };
        return (
            <div className="user-selection-ctr">
                {isUserSelected && (
                    <div className="selected-users-ctr">
                        {selectedUsersRenderer()}
                    </div>
                )}
                <AppButton
                    buttonLabel={buttonLabel}
                    clickHandler={this.onSelectUser}
                />
                <AppIcon iconCls="icon-required-field" />
            </div>
        );
    },

    renderUserSelectionModal: function () {
        return (
            <SkilltronUI.util.UserSelectionWidget
                ctrCls="add-certificate-user-selection"
                allowMultiSelect={false}
                onCancel={this.onCloseUserSelection}
                onProcessSelection={this.onUserSelection}
                user={this.props.user}
                proceedButtonLabel={function(){ return "Proceed";}}
            />
        );
    },
    onUserSelection: function (selectedUsers) {
        this.setState({
                selectedUsers: selectedUsers,
            }, this.onCloseUserSelection);
    },

    onSelectUser: function () {
        this.setState({
            showUserSelection: true,
        });
    },

    onCloseUserSelection: function () {
        this.setState({
            showUserSelection: false,
        });
    },

    isFormFilled: function () {
        const {
            issuingAuthority,
            accreditation,
            issuedOn
        } = this.state;
        if(issuingAuthority?.value && accreditation?.value && issuedOn && this.isUserSelected()){
            return issuingAuthority.value.length > 0 && accreditation.value.length > 0;
        }
        return false;
    },

    onFormClose: function () {
        this.props.onFormClose();
    },

    renderFieldWithLabel: function (label, field, showRequiredIcon) {
        return (
            <div className="form-field-with-label">
                <div className="field-label">
                    <div className="field-name-text">{label}</div>
                    {showRequiredIcon && <AppIcon iconCls="icon-required-field" />}
                </div>
                {field}
            </div>
        );
    },

    setCertificateImage(selectedImage, isImage = true) {
        this.setState({
            certificateImage: selectedImage,
            isImageSelected: isImage,
        });
    },

    getIssuingAuthorityOptions: function () {
        return this.state.issuingAuthorityTags.map((tag) => {
            let tagLabel =
                tag === Skilltron.model.UserCertificate.DisprzAuthorityId
                    ? this.props.user.getUserCertificateIssuingAuthority()
                    : tag;
            return {
                value: tag,
                label: tagLabel,
            };
        });
    },

    onIssuingAuthoritySearch: function (searchText) {
        this.setState({
            issuingAuthoritySearchText: searchText,
        });
    },

    selectIssuingAuthority: function (issuingAuthority) {
        this.setState({
            issuingAuthority: issuingAuthority,
        });
    },

    onAccreditationSearch: function (searchText) {
        this.setState({
            accreditationSearchText: searchText,
        });
    },

    getAccreditationOptions: function () {
        return this.state.accreditationTags.map((tag) => ({
            value: tag,
            label: tag,
        }));
    },

    selectAccreditation: function (accreditation) {
        this.setState({
            accreditation: accreditation,
        });
    },

    saveCertificate: function (pdfUrl = "") {
        var certificateToSave = new Skilltron.model.UserCertificate({
            userCertificateId: this.props.editData ? this.props.editData.userCertificateId : 0,
            userId: this.props.showUserSelect ? this.state.selectedUsers[0].userId : this.props.user.userId,
            issuingAuthority: this.state.issuingAuthority.value,
            courseAccreditationName: this.state.accreditation.value,
            issuedOn: moment(this.state.issuedOn),
            validUntil: moment(this.state.validUntil),
            certificatePDFUrl: pdfUrl || "",
            certificateImageUrl: !pdfUrl ? this.state.certificateImage : "",
        });
        var me = this;
        var saveOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/saveUserCertificate"),
            parameterString: JSON.stringify(certificateToSave),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var newCertificate = JSON.parse(data);
                if (newCertificate) {
                    me.onFormClose();
                    me.props.onSaveCertificate();
                } else {
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("learnerCertificates.addCertificateForm.failedMsg"),
                    });
                }
            },
        });
        saveOperation.submitRequest({
            errorHandler: (statusCode, status, response) => {
                Skilltron.app.AppHelper.hideLoadingMask();
                const responseObj = JSON.parse(response || "{}");
                if (responseObj?.message === "Invalid password") {
                    this.showMessageOnUploadError({
                        errorCode: SkilltronUI.util.ResumableJS.ErrorCodes.PasswordProtectedFile,
                    });
                } else {
                    this.showMessageOnUploadError();
                }
            },
        });
    },

    uploadImageAndSave() {
        Skilltron.app.AppHelper.showLoadingMask();
        if (this.state.isImageSelected) {
            this.saveCertificate();
            return;
        }
        this.resumableRef?.addFile(this.state.certificateImage);
    },

    onFileUploadComplete(fileInfo) {
        this.saveCertificate(fileInfo?.consumableUrl);
    },

    renderDatesCtr(){
        const { issuedOn, validUntil } = this.state;
        return(
        <div className="datepicker-ctr">
            <div className="datepicker-item">
                <DatePicker
                    uniqueId={1711612892127}
                    key={issuedOn || 'issuedOn'}
                    ctrCls="disprz-datePicker"
                    label={S.getLocaleText("learnerCertificates.addCertificateForm.issuedOn")}
                    defaultDates={issuedOn ? [new Date(issuedOn)] : undefined}
                    onChange={(v) => this.setState({issuedOn: moment(v)})}
                    maxDate={new Date()}
                    isRequired={true}
                />
                {issuedOn && <AppButton
                    buttonCls="clear-btn"
                    buttonIconCtrCls="clear-icon"
                    buttonIconCls="icon-close-delete"
                    clickHandler={()=> this.setState({issuedOn: null})}
                />}
            </div>
            <div className="datepicker-item">
                <DatePicker
                    uniqueId={1711612892128}
                    key={validUntil || 'validUntil'}
                    ctrCls="disprz-datePicker"
                    label={S.getLocaleText("learnerCertificates.addCertificateForm.validUntil")}
                    defaultDates={validUntil ? [new Date(validUntil)]: undefined}
                    onChange={(v) => this.setState({validUntil: moment(v)})}
                    minDate={issuedOn?.toDate() || new Date()}
                    yearRange={[2000,new Date().getFullYear() + 100]}
                />
                {validUntil && <AppButton
                    buttonCls="clear-btn"
                    buttonIconCtrCls="clear-icon"
                    buttonIconCls="icon-close-delete"
                    clickHandler={()=> this.setState({validUntil: null})}
                />}
            </div>
        </div>);
    }
});
