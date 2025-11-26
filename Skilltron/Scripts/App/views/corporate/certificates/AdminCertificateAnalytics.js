Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.certificates");

import CERTIFICATE_IMPORT_TYPE from '../../../model/certificate/CertificateImportTypes';
import VIEW_STATE from "../../../model/certificate/CertificateBulkImportViewState";
import CertificateBulkImportView from './CertificateBulkImportView';
import SendEmailModal from "./SendEmailCertificateZip/SendEmailModal";
import { isVersionEnabled } from '../../versioning/helper/VersioningHelper';

const EXPORT_CERTIFICATE_LIMIT = 30000;
const ExpandedOptions = {
    DELETE: 'DELETE'
}

SkilltronUI.view.corporate.certificates.AdminCertificateAnalytics = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.ProgressExportMixin],
    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number.isRequired
    },

    getInitialState: function () {
        this.expandedOptionsRef = null;

        return {
            isDataLoading: false,
            certificateAnalytics: [],
            totalCount: 0,
            searchData: null,
            limit: 10,
            selectedFilters: {},
            isFilterApplied: false,
            currentPaginationIndex: 1,
            localFileSelector: null,
            showCertificateAddForm: false,
            certificateToEdit: null,
            searchWidgetKey: this.getSearchWidgetKeyForTheMoment(),
            selectedExportOption: 0,
            showZipView: false,
            isExternalCertificateEnabled: false,
            bulkImportViewState: VIEW_STATE.INITIAL_VIEW,
            selectedIds: [],
            selectedExpandedOption:""
        }
    },

    getSearchWidgetKeyForTheMoment: function () {
        return moment().toISOString();
    },

    componentDidMount: function () {
        this.getCertificateAnalyticsData();
    },

    showFetchingMessage: function () {
        return (
            <div className="admin-certificate-analytics-empty-view text-center certificates-view-ctr">
                <div className="spinner"/>
                <div className="loading-message">
                    {S.getLocaleText("admin.certificatesView.loadingCertificateAnalyticsMsg")}
                </div>
            </div>
        );
    },

    showEmptyData: function () {
        return <div>{S.getLocaleText("admin.certificatesView.noDataMsg")}</div>;
    },

    showData: function () {
        const { bulkImportViewState, certificateAnalytics } = this.state;
        var additionalUserFilters = [{
            type: "text",
            key: "uniqueId",
            label: S.getLocaleText("admin.certificatesView.certificateNumberLabel")
        }];
        var exportOptions = this.getExportOptions();
        var exportCls = "";
        if(certificateAnalytics.length === 0){
            exportCls = "disable"
        }
        return (
            <div className="certificate-analytics-admin-container">
                <div className={"certificate-user-wise-analytics"}>
                    <div className={"report-header"}>
                        <SkilltronUI.util.UserSearchFilter
                            key="analytics-user-search-filter"
                            isSearchInProgress={this.state.isDataLoading}
                            onSearch={this.onSearch}
                            additionalUserFilters={additionalUserFilters}
                            user={this.props.user}
                        />
                        <div className="buttons-ctr">
                            <SkilltronUI.util.ModalGroupedFilter
                                ctrCls={"admin-certificates-filter-ctr"}
                                key="admin-certificates-filter"
                                user={this.props.user}
                                userContext={this.props.userContext}
                                filterOptions={this.state.applicableFilters}
                                onFilterUpdate={this.onFilterUpdate}
                                onFilterApply={this.onFilterApply}
                                isFilterApplied={this.state.isFilterApplied}
                                selectedFilters={this.state.selectedFilters}
                                filterSections={this.getFilterSectionsAsObjects()}
                                filterTitle={S.getLocaleText("admin.certificatesView.filterTitle")}
                                sortByFieldForSection={{issuedOn: "value", validUntil: "value"}}
                            />
                            <div className={"export-certificates-ctr"}>
                                <SelectControl
                                    className={"export-certificates-dropdown"}
                                    value={this.state.selectedExportOption}
                                    options={this.getImportOptions()}
                                    onChange={this.onSelectImportType}
                                    searchable={false}
                                    disabled={false}
                                    placeholder={S.getLocaleText("admin.certificatesView.addCertificateLabel")}
                                />
                            </div>
                            <div className={`export-certificates-ctr ${exportCls}`}>
                                <SelectControl
                                    className={"export-certificates-dropdown"}
                                    options={exportOptions}
                                    onChange={this.selectExportType}
                                    searchable={false}
                                    disabled={certificateAnalytics.length === 0}
                                    placeholder={S.getLocaleText("admin.certificatesView.exportCertificatesLabel")}
                                />
                            </div>
                            {this.renderExpandedOptions()}
                            <CertificateBulkImportView
                                viewState={bulkImportViewState}
                                onClose={this.onBulkImportClose}
                            />
                        </div>
                    </div>
                    {this.renderCertificates()}
                </div>
                {this.state.showCertificateAddForm && this.renderCertificateAddForm() }
                {this.state.showZipView && this.renderSendEmailModal()}
                {this.renderExpandedOptionView()}
            </div>
        );
    },

    onCertificateEdit: function (selectedCertificate) {
        this.setState({
            certificateToEdit: selectedCertificate,
            showCertificateAddForm: true
        });
    },

    exportUserCertificates: function () {
        var request = {};
        request.workSheetName = S.getLocaleText("admin.certificatesView.workSheetName");
        request.fileName = "{0}-{1}.xlsx".format("User_Certificates_List", Skilltron.app.SimpleFileHelper.getTimestampForFileExport());
        request.timeZoneOffsetInMins = moment().utcOffset();
        var searchData = this.state.searchData;
        if (searchData) {
            if (searchData.searchString && searchData.searchString.length > 0) {
                request.searchText = searchData.searchString.trim().toLowerCase();
            }
            if (searchData.firstName && searchData.firstName.length > 0) {
                request.firstNameSearch = searchData.firstName;
            }
            if (searchData.lastName && searchData.lastName.length > 0) {
                request.lastNameSearch = searchData.lastName;
            }
            if (searchData.userId && searchData.userId.length > 0) {
                request.userIdSearch = searchData.userId;
            }
            if (searchData.email && searchData.email.length > 0) {
                request.emailSearch = searchData.email;
            }
            if (searchData.uniqueId && searchData.uniqueId.length > 0) {
                request.uniqueIdSearch = searchData.uniqueId;
            }
            if (searchData.userFieldFilters && searchData.userFieldFilters.length > 0) {
                request.udfFilterCriteria = this.getUdfFiltersAsObjects(searchData.userFieldFilters);
            }

        }
        var filterQueries = Object.keys(this.state.selectedFilters);
        filterQueries.forEach(function (query) {
            request[query]  = this.state.selectedFilters[query].map(function (val) {
                return val.value
            }).join(",");
        }, this);
        this.getExcelExport("exportUserCertificates", request);
    },

    showCertificateAddForm: function () {
        this.setState({
            showCertificateAddForm: true
        });
    },

    closeAddCertificateForm: function () {
        this.setState({
            showCertificateAddForm: false,
            certificateToEdit: null
        });
    },

    renderCertificateAddForm: function () {
        return (
            <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay add-certificate-overlay">
                <SkilltronUI.view.corporate.certificates.AddCertificateForm
                    key={this.state.certificateToEdit ? this.state.certificateToEdit.userCertificateId : "new_certificate_form"}
                    ctrCls="admin-certificate-add"
                    user={this.props.user}
                    userContext={this.props.userContext}
                    onFormClose={this.closeAddCertificateForm}
                    showUserSelect
                    onSaveCertificate={this.getCertificateAnalyticsData}
                    editData={this.state.certificateToEdit}
                />
            </SkilltronUI.util.LocalizedOverlay>
        );
    },

    handlePageIndexChange: function (index) {
        if (index !== this.state.currentPaginationIndex) {
            this.setState({
                currentPaginationIndex: index,
                isDataLoading: true
            }, function () {
                this.getCertificateAnalyticsData();
            });
        }
    },

    onFilterUpdate: function (updatedFilterSelections) {
        this.setState({
            selectedFilters: updatedFilterSelections
        });
    },

    onFilterApply: function () {
        var queryStringWithFilters = this.getQueryStringFromSelectedFilters();
        var isFilterApplied = Boolean(queryStringWithFilters);
        this.setState({
            isFilterApplied: isFilterApplied
        });
        this.clearStateAndCall(this.getCertificateAnalyticsData);
    },

    clearStateAndCall: function (callback) {
        var initialState = {
            certificateAnalytics: [],
            currentPaginationIndex: 1,
            limit: 10,
            totalCount: 0,
            isDataLoading: true
        };
        this.setState(initialState, callback);
    },

    getFilterSectionsAsObjects: function () {
        var filterSections = [
            {
                sectionId: "certificateType",
                title: S.getLocaleText("admin.certificatesView.certificateTypeLabel")
            },
            {
                sectionId: "issuedBy",
                title: S.getLocaleText("admin.certificatesView.issuedByLabel")
            },
            {
                sectionId: "issuedOn",
                title: S.getLocaleText("admin.certificatesView.issuedWithLabel")
            },
            {
                sectionId: "validUntil",
                title: S.getLocaleText("admin.certificatesView.validUntilLabel")
            },

        ];
        return filterSections;

    },

    onSearch: function (searchData) {
        if (this.state.isDataLoading) {
            return;
        }
        var me = this;
        this.setState({
            searchData: searchData,
            currentPaginationIndex: 1,
            totalCount: 0,
            isDataLoading: true
        }, function () {
            me.getCertificateAnalyticsData();
        });
    },

    getCertificateAnalyticsData: function () {
        var me = this;
        var getAnalyticsOperation = new Heuristix.AjaxCaller({
            serviceUrl: me.getCertificateAnalyticsUrl(),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                var data = JSON.parse(response);
                var transformedUsersWithCertificates = me.getTransformedAnalyticsData(data.usersWithCertificates);
                me.setState({
                    certificateAnalytics: transformedUsersWithCertificates,
                    totalCount: data.totalCount,
                    isDataLoading: false,
                    userDefinedFields: data.userDefinedFields,
                    applicableFilters: me.getModelledFilterOptions(data.applicableFilters),
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    searchData: me.state.searchData,
                    searchWidgetKey: me.getSearchWidgetKeyForTheMoment()
                });
            }
        });
        getAnalyticsOperation.submitRequest();
    },

    getTransformedAnalyticsData: function (userCertificates) {
        return userCertificates.map(function (userCertificate) {
            return userCertificate;
        });
    },

    getModelledFilterOptions: function (filters) {
        var modelledFilterOptions = filters.map(function (filterOption) {
            if (filterOption.filterSection === "issuedBy" && !filterOption.filterValueId) {
                filterOption.filterValueId = filterOption.filterValueString;
                if (filterOption.filterName === "disprz-platform") {
                    filterOption.filterName = this.props.user.getUserCertificateIssuingAuthority();
                }
            }
            if (filterOption.filterSection === "issuedOn" || filterOption.filterSection === "validUntil") {
                filterOption.filterName = this.getFilterNameBasedOnDateOption(filterOption.filterValueId);
            }
            return filterOption;
        }, this);
        return modelledFilterOptions;
    },

    getFilterNameBasedOnDateOption: function (dateOption) {
        return dateOption === 0
                    ? S.getLocaleText("admin.certificatesView.noExpiryLabel")
                        : Skilltron.model.DateFilterOptionTypesNew.getLabel(dateOption);
    },

    getRowsForCertificateAnalytics: function () {
        return this.state.certificateAnalytics;
    },

    getOffsetBasedOnPage: function () {
        var offset = this.state.currentPaginationIndex === 1 ? 0 : this.state.limit * (this.state.currentPaginationIndex - 1);
        return offset;
    },

    getAnalyticsColumns: function () {
        var me = this;

        var columns = [
            {
                key: "userFullName",
                name: S.getLocaleText("common.userFullName"),
                cls: "break-long-text half-string-column",
                sortable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return Skilltron.app.AppHelper.toTitleCase(data.userFullName)
                }
            },
            {
                key: "userName",
                name: S.getLocaleText("common.userName"),
                cls: "break-long-text half-string-column",
                sortable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "email",
                name: S.getLocaleText("common.email"),
                cls: "break-long-text half-string-column",
                sortable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "courseAccreditationName",
                name: S.getLocaleText("admin.certificatesView.courseAccreditationLabel"),
                cls: "break-long-text half-string-column",
                sortable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "issuingAuthority",
                name: S.getLocaleText("admin.certificatesView.issuingAuthorityLabel"),
                cls: "break-long-text half-string-column",
                sortable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    if (data.issuingAuthority === "disprz-platform") {
                        return me.props.user.getUserCertificateIssuingAuthority();
                    } else {
                        return data.issuingAuthority;
                    }
                }
            },
            {
                key: "certificateType",
                name: S.getLocaleText("admin.certificatesView.certificateTypeLabel"),
                cls: "break-long-text half-string-column",
                sortable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (row) {
                    switch (row.certificateType) {
                        case 1:
                            return S.getLocaleText("admin.certificatesView.internalLabel");
                        case 2:
                            return S.getLocaleText("admin.certificatesView.externalLabel");
                        case 3:
                            return S.getLocaleText("common.journey");
                        case 4:
                            return S.getLocaleText("microExperiences.supervisedOjt");
                        default:
                            return S.getLocaleText("admin.certificatesView.internalLabel");
                    }
                }
            },
            {
                key: "issuedOn",
                name: S.getLocaleText("admin.certificatesView.issuedOnLabel"),
                cls: "break-long-text half-string-column",
                sortable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (row) {
                    return row.issuedOn ? moment.utc(row.issuedOn).format("MMM Do,YYYY") : null;
                }
            },
            {
                key: "validUntil",
                name: S.getLocaleText("admin.certificatesView.validUntilLabel"),
                cls: "break-long-text half-string-column",
                sortable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (row) {
                    return row.validUntil ? moment(row.validUntil).format("MMM Do, YYYY") : S.getLocaleText("admin.certificatesView.noExpiryLabel");
                }
            },
            {
                key: "uniqueId",
                name: S.getLocaleText("admin.certificatesView.certificateNumberLabel"),
                cls: "break-long-text half-string-column",
                sortable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (row) {
                    return row.uniqueId ? row.uniqueId : "-";
                }
            }
        ];

        if(isVersionEnabled(me.props.user)){
           let versionColumn = {
                key: "versionNumber",
                name: S.getLocaleText("versioning.common.versionLabel"),
                cls: "col-sm-2 col-xs-5 break-long-text",
                sortable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: ({versionNumber}) => {
                    const version = `${versionNumber}.0`;
                    return versionNumber ? <span style={{textAlign: 'center'}}>{version}</span> : <b>-</b>;       
                }
            };

            columns.splice(4,0,versionColumn);
        }

        if (this.state.userDefinedFields) {
            this.state.userDefinedFields.forEach(function (field) {
                columns.push({
                    key: "{0}".format(field.fieldId), // this is used for server side sorting
                    name: field.fieldName,
                    cls: "break-long-text half-string-column",
                    sortable: false,
                    type: Skilltron.model.ColumnType.STRING
                });
            });
        }
        return columns;
    },

    getCertificateAnalyticsUrl: function () {
        const queryString = this.getQueryString();
        var serverUrl = Skilltron.app.AppHelper.getServerUrl("api/admin/getUsersForCertificateAnalytics{0}".format(queryString));
        return serverUrl;
    },

    getQueryStringFromSelectedFilters: function () {
        var filterQueryString = "";
        var filterQueries = Object.keys(this.state.selectedFilters);
        filterQueries.forEach(function (query) {
            filterQueryString += "&";
            filterQueryString += query + "=" + this.state.selectedFilters[query].map(function (val) {
                return val.value
            }).join(",");
        }, this);
        return filterQueryString;
    },

    getUdfFiltersAsObjects: function (selectedFilters) {
        var transformedFilterArray = selectedFilters.reduce(function (acc, item) {
            if (item.fieldType === "List") {
                acc.push({
                    fieldId: item.fieldId,
                    fieldValue: item.listItemIds.join(",")
                })
            } else {
                acc.push({
                    fieldId: item.fieldId,
                    fieldValue: item.fieldValueSearchString
                })
            }
            return acc;
        }, [], this);
        return JSON.stringify(transformedFilterArray);
    },

    getExportOptions:function(){
        return [
            {
                value: 1,
                label: S.getLocaleText("admin.certificatesView.exportCerticatesOptions.exportAsExcel")
            },
            {
                value: 2,
                label: S.getLocaleText("admin.certificatesView.exportCerticatesOptions.exportAsZip")
            }
        ];
    },

    selectExportType:function(selectedItem){
        switch (selectedItem.value) {
            case 1:
                this.exportUserCertificates();
                break;
            case 2:
                this.renderSendEmailZipView();
                break;

            default:
                break;
        }
    },

    sendCertificateZipEmail: function () {
        this.toggleSendEmailZipView();
        Skilltron.app.AppHelper.showLoadingMask({ text: S.getLocaleText("common.loading") });
        let queryString = this.getQueryString() + `&canIncludeExternalCertificate=${true}&isZipReport=${true}`;
        var sendCertificateZipEmail = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(`api/admin/sendCertificatesZipEmail${queryString}`),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        sendCertificateZipEmail.submitRequest();
    },

    renderSendEmailZipView: function () {
         // Show email zip view if user have email
         if (Skilltron.app.AppHelper.validateEmail(this.props.user.email)) {
             // Show alert if total records count is more than EXPORT_CERTIFICATE_LIMIT (10000)
            if (this.state.totalCount > EXPORT_CERTIFICATE_LIMIT) {
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("admin.certificatesView.exportCertificateError")
                })
            } else {
                this.toggleSendEmailZipView()
            }
        } else {
            // Show alert if the user don't have email
            Skilltron.app.AppHelper.showUserAlert({
                messageText: S.getLocaleText("admin.certificatesView.emailValidationMessage")
            })
        }
    },

    toggleSendEmailZipView: function () {
        this.setState(prevState => ({
            showZipView: !prevState.showZipView
          }));
    },

    renderSendEmailModal: function () {
        return <SendEmailModal
                    toggleSendEmailZipView = {this.toggleSendEmailZipView}
                    sendCertificateZipEmail = {this.sendCertificateZipEmail}
                />
    },

    getQueryString () {
        let offset = this.getOffsetBasedOnPage();
        let queryString = "?limit={0}&offset={1}".format(this.state.limit, offset);
        let searchData = this.state.searchData;
        if (searchData) {
            if (searchData.searchString && searchData.searchString.length > 0) {
                queryString += "&searchText={0}".format(encodeURIComponent(searchData.searchString.trim().toLowerCase()));
            }
            if (searchData.firstName && searchData.firstName.length > 0) {
                queryString += "&firstName={0}".format(encodeURIComponent(searchData.firstName));
            }
            if (searchData.lastName && searchData.lastName.length > 0) {
                queryString += "&lastName={0}".format(encodeURIComponent(searchData.lastName));
            }
            if (searchData.userId && searchData.userId.length > 0) {
                queryString += "&userId={0}".format(encodeURIComponent(searchData.userId));
            }
            if (searchData.email && searchData.email.length > 0) {
                queryString += "&email={0}".format(encodeURIComponent(searchData.email));
            }
            if (searchData.uniqueId && searchData.uniqueId.length > 0) {
                queryString += "&uniqueId={0}".format(encodeURIComponent(searchData.uniqueId));
            }
            if (searchData.userFieldFilters && searchData.userFieldFilters.length > 0) {
                queryString += "&filterCriteria={0}".format(encodeURIComponent(this.getUdfFiltersAsObjects(searchData.userFieldFilters)));
            }
        }
        queryString += this.getQueryStringFromSelectedFilters();
        queryString += "&timeZoneOffset={0}".format(moment().utcOffset());
        return queryString;
    },

    renderExpandedOptionView(){
        const {selectedExpandedOption} = this.state;
        const onClose = () => {
            this.setState({
                selectedExpandedOption: "",
                selectedIds: [],
                currentPaginationIndex: 1,
                searchWidgetKey: this.getSearchWidgetKeyForTheMoment(),
            },()=> this.getCertificateAnalyticsData())
        }
        switch(selectedExpandedOption){
            case ExpandedOptions.DELETE:
                return (
                    <SkilltronUI.util.LocalizedOverlay
                        ctrCls="full-app-overlay bulk-upload-certificate-overlay">
                        <div className="bulk-upload-modal bulk-delete-modal">
                            <div className="modal-header">
                                <div>
                                    {S.getLocaleText("admin.certificatesView.bulkDelete.bulkDeleteTitle")}
                                </div>
                            </div>
                            <div className="modal-body">
                            <div className="completion-ctr">
                                <div className="img-ctr">
                                    <img src={"Images/Success.svg"} className={"success-img"} />
                                </div>
                                <span className="primary-text">
                                    {S.getLocaleText("admin.certificatesView.bulkDelete.deleteSuccess")}
                                </span>
                                <span>
                                    {S.getLocaleText("admin.certificatesView.bulkDelete.backgroundProcessMsg")}
                                </span>
                            </div>
                            </div>
                            <div className="modal-footer">
                                <AppButton
                                    buttonLabel="common.closeButton"
                                    clickHandler={onClose}
                                />
                            </div>
                        </div>
                    </SkilltronUI.util.LocalizedOverlay>)
            default:
                return;
        }
    },

    onSelectExpandedOptions(selectedItem){
        switch(selectedItem.value){
            case ExpandedOptions.DELETE:
                const {selectedIds} = this.state;
                Skilltron.app.AppHelper.showLoadingMask({
                    text: S.getLocaleText("admin.certificatesView.bulkDelete.deletion")
                });

                new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getModularMonolithApiUrl("v1/api/certificate/bulk/delete"),
                    headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
                    callType: Heuristix.AjaxCaller.MethodTypes.POST,
                    parameterString: JSON.stringify(selectedIds),
                    callback: () => {
                        Skilltron.app.AppHelper.hideLoadingMask();
                        this.setState({
                            selectedExpandedOption: selectedItem.value
                        }, ()=> Skilltron.app.AppHelper.hideLoadingMask());
                    }
                }).submitRequest();
                break;

            default:
                return;
        }
    },

    renderExpandedOptions(){
        const {selectedIds} = this.state;
        const options = [
            {
                value: ExpandedOptions.DELETE,
                label: S.getLocaleText("common.delete"),
                disabled: selectedIds.length == 0
            }
        ];
        const valueRenderer = () => "";
        const onChange = (e) => {
            const dropdown = this.expandedOptionsRef;
            dropdown?.handleMouseDown(e);
        };

        return(
            <div className="expanded-option" onClick={onChange}>
                <AppIcon ctrCls="three-dots-icon" iconCls="icon-more" />
                <SelectControl
                    ref={(ref) => {this.expandedOptionsRef = ref}}
                    className="expanded-option-select"
                    value=""
                    valueRenderer={valueRenderer}
                    searchable={false}
                    clearable={false}
                    options={options}
                    onChange={this.onSelectExpandedOptions}
                />
            </div>
        );
    },

    getImportOptions(){
        return [
            {
                value: CERTIFICATE_IMPORT_TYPE.SINGLE_IMPORT,
                label: S.getLocaleText("admin.certificatesView.singleImportCertificateLabel")
            },
            {
                value: CERTIFICATE_IMPORT_TYPE.BULK_IMPORT,
                label: S.getLocaleText("admin.certificatesView.bulkImportCertificatesLabel")
            }
        ];
    },

    onSelectImportType(selectedItem){
        switch (selectedItem.value) {
            case CERTIFICATE_IMPORT_TYPE.SINGLE_IMPORT:
                this.showCertificateAddForm();
                break;
            case CERTIFICATE_IMPORT_TYPE.BULK_IMPORT:
                this.setState({
                    bulkImportViewState: VIEW_STATE.FILE_SELECTION_VIEW,
                })
                break;
            default:
                break;
        }
    },

    onBulkImportClose() {
        this.setState({
            bulkImportViewState: VIEW_STATE.INITIAL_VIEW,
        });
    },

    renderCertificates(){
        const {
            totalCount,
            loadingState,
            isDataLoading,
            currentPaginationIndex,
            searchWidgetKey,
            certificateAnalytics,
            selectedIds,
        } = this.state;

        const rowsData = certificateAnalytics?.map((row) => {
            row.isSelectable = (data)=> data.certificateType == 2; //?External Certificates only deletable
            row.notSelectableReason = ()=> "";
            return row;
        });

        const onRowChecked = (_, affectedRows, isChecked, isRowClick) => {
            if (isRowClick) {
                this.setState({
                    certificateToEdit: { ...affectedRows.data },
                    showCertificateAddForm: true,
                });
            } else {
                let newSelectedIds;
                const affectedIds = Array.isArray(affectedRows)
                    ? affectedRows.filter(({data}) => data.certificateType == 2)
                        .map((r) => r.identifier)
                    : [affectedRows.identifier];

                if (isChecked) {
                    newSelectedIds = [
                        ...new Set(selectedIds.concat(affectedIds)),
                    ];
                } else {
                    newSelectedIds = selectedIds.filter(
                        (id) => !affectedIds.includes(id)
                    );
                }

                this.setState({
                    selectedIds: newSelectedIds,
                });
            }
        };

        const onClearAllSelection = () => {
            this.setState({
                selectedIds: []
            });
        };

        return (
            <div className={"user-completion-listing"}>
                <SkilltronUI.util.SearchWidgetV2
                    key={searchWidgetKey}
                    defaultSelectedList={selectedIds}
                    rowsData={rowsData}
                    totalCount={totalCount}
                    columns={this.getAnalyticsColumns()}
                    identifierColumn="userCertificateId"
                    ctrCls={"col-xs-12 no-padding "}
                    editable={false}
                    deletable={false}
                    hideBottomButtons={true}
                    searchable={false}
                    isPagingNeeded={true}
                    pageLoadingState={loadingState}
                    onPageIndexChange={this.handlePageIndexChange}
                    pagingType={Skilltron.model.PagingType.NUMBERED}
                    isProcessing={isDataLoading}
                    serverSideSorting={true}
                    serverSidePaging={true}
                    nonSelectable={false}
                    pageSize={10}
                    currentPaginationIndex={currentPaginationIndex}
                    onClearAllSelection={onClearAllSelection}
                    onRowChecked={onRowChecked}
                    disableAllRecordsSelection={true}
                    disableSelectOnRowClick={true}
                    disableRowClickForDisabledRow={false}
                />
            </div>
        );
    }

});
