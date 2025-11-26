import moment from 'moment/moment';
import ShareHelper from '../../../helpers/ShareHelper';
import { connect } from 'react-redux';
import { getAllUserCertificates } from './CertificateActions';
import LearningProgressWidgetHelper from '../../../helpers/LearningProgressWidgetHelper';
import DisprzSort from '../../../components/disprz-components/Sort/DisprzSort';
import withUniqueId from '../../../components/hoc/uniqueIdForComponents/withUniqueId';
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.certificates");

const LearnerCertificatesView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin,SkilltronUI.mixin.SessionPersisterMixin, SkilltronUI.mixin.LogglyMixin],
    propTypes:{
        user:React.PropTypes.object.isRequired,
        userContext:React.PropTypes.number,
        ctrCls:React.PropTypes.string,
        updateWidgetTitle:React.PropTypes.func,
        onRendered:React.PropTypes.func,
        isFullScreen:React.PropTypes.bool

    },
    getDefaultProps:function(){
        return {
            ctrCls:"",
            isFullScreen:false,
            onRendered:Utils.emptyFn,
            updateWidgetTitle:Utils.emptyFn,
            userCertificates:[]
        }
    },
    getInitialState:function(){
        var sessionInitialState=this.getSessionInitialState();
        return {
            userCertificates:this.props.userCertificates,
            selectedSortType:sessionInitialState.selectedSortType,
            selectedFilters:sessionInitialState.selectedFilters,
            isFilterApplied:false,
            certificateToShow:false,
            showCertificateAddForm:false,
            selectedSortBy: null,
            selectedSortOrder: null,
            selectedSortTypeDashboard: null
        }
    },
    //Mandatory method for SessionPersisterMixin
    getSessionStateVariableMap: function (){
        var map={};
        map[Skilltron.app.StaticDataHelper.LearnerViewCachedItems.leaderboardWidget]={
            "selectedSortType":{
                initialValue:null
            },
            "selectedFilters":{
                initialValue:{}
            }
        };
        return map;
    },

    componentDidMount:function(){
        Heuristix.appEvents.bind("corporateflow:learnerWidgetInView", this.onWidgetInView, this);
        this.fetchUserCertificates();
    },

    componentDidUpdate(prevProps) {
        if (prevProps.selectedFilterValue !== this.props.selectedFilterValue) {
            this.onWidgetInView("learnerCertificatesView",true);
        }
    },

    onWidgetInView:function(widgetId, forceApiCall =false){
        if(widgetId==="learnerCertificatesView"){
            if(forceApiCall || !this._fetched && this.state.userCertificates.length === 0){
                this.logInitialTime(this.props.user, this.props.logInfo);
                this.getUserCertificates();
            }
            else
            {
                this.refreshWidgetRendering();
            }
        }
    },

    //On refreshing the full screen , need to fetch the user certificates from the API.
    fetchUserCertificates(){

        const { userCertificates = [] }= this.state;
        const { isFullScreen } = this.props; 

        if(isFullScreen){
            if(userCertificates.length === 0)
            {
                this.getUserCertificates();  
            }
            else {
                this.setState({
                    loadingState: userCertificates.length > 0 
                                    ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE 
                                    : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                })
            }
        }
    },

    refreshWidgetRendering(){

        const { userCertificates = [] } = this.state;
        const { user } = this.props;
        let isEmptyWidget = userCertificates.length === 0 && !user.canAddCertificate()
        let onRender={
            showViewAll: userCertificates.length>0,
            additionalItemsToRender: isEmptyWidget ? [] : [this.renderSort(),this.renderFilter(),this.renderCertificateAddButton()]
        };

        this.props.onRendered(onRender); 

        this.setState({
            loadingState: userCertificates.length > 0 
                            ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE 
                            : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
        })
    },

    showEmptyData:function(){
        var msg = S.getLocaleText("learnerCertificates.noCertificatesEarned");
        if (this.props.user.canAddCertificate()) {
            msg = "{0} {1}".format(msg, S.getLocaleText("learnerCertificates.addCertificateMsg"));
        }
        if(this.props.isDashboardView) {
            msg = S.getLocaleText("learnerCertificates.emptyLearnerCertificateMsg");
            let description = S.getLocaleText("learnerCertificates.emptyLearnerCertificateDesc"); 
            return (
                <div className="widget-empty-content-ctr dashboard">
                    <img className="widget-empty-content-image" src="Images/LearnerLanding/EmptyCertificateViewIcon.svg"/>
                    <div className={"widget-empty-content-msg"}>{msg}</div>
                    <div className={"widget-empty-content-desc"}>{description}</div>
                    {this.state.showCertificateAddForm && this.renderCertificateAddForm()}
                </div>);
        }
        return (
            <div className="widget-empty-content-ctr">
                <img className="widget-empty-content-image" src="Images/illustrations/withaward.svg"/>
                <div className={"widget-empty-content-msg"}>{msg}</div>
                {this.state.showCertificateAddForm && this.renderCertificateAddForm()}
            </div>);
    },
    showFetchingMessage:function(){
        return this.renderLearnerCertificatesListing(true);
    },
    showData:function(){
        return this.renderLearnerCertificatesListing(false);
    },
    getUserCertificates:function(){
        var me=this;
        this._fetched=true;
        const filterParams = {
            fromTimePeriod:this.props?.fromTimePeriod,
            toTimePeriod:this.props?.toTimePeriod
        }
        const serviceUrl = LearningProgressWidgetHelper.withTimePeriodParams(Skilltron.app.AppHelper.getServerUrl("api/user/getCertificatesForUser"),filterParams)
        var getCertificatesOperation=new Heuristix.AjaxCaller({
            serviceUrl: serviceUrl,
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            userName: this.props.user.userName,
            dbPointer: this.props.user.dbPointer,
            callback: function (response){
                me.logLoadedTime()
                var certificateList=JSON.parse(response).userCertificates;
                var modelledCertificates=certificateList.map(function(certificateData){
                    return new Skilltron.model.UserCertificate(certificateData);
                });
                var defaultSortedCertificates=me.getDefaultSortedCertificates(modelledCertificates);
                me.setState({
                    loadingState:modelledCertificates.length > 0 ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                    userCertificates:defaultSortedCertificates
                });
                me.setFilterOptionsAndMapToCertificates();
                me.props.getAllUserCertificates(defaultSortedCertificates);
                var isEmptyWidget = defaultSortedCertificates.length === 0 && !me.props.user.canAddCertificate();
                var onRender={
                    showViewAll: defaultSortedCertificates.length>0,
                    additionalItemsToRender: isEmptyWidget ? [] : [me.renderSort(),me.renderFilter(),me.renderCertificateAddButton()]
                };

                me.props.onRendered(onRender);
            }
        });
        getCertificatesOperation.submitRequest();
    },
    getDefaultSortedCertificates:function(certificates){
        certificates.sort(function(a,b){
            if(a.validUntil < b.validUntil) return -1;
            if(a.validUntil > b.validUntil) return 1;
            if(a.issuedOn > b.issuedOn) return -1;
            if(a.issuedOn < b.issuedOn) return 1;
            return 0;
        });
        return certificates;

    },
    getMockCertificatesToRender:function(){
        var mockCertificates=[];
        for(var i=0;i<20;i++){
            mockCertificates.push(new Skilltron.model.UserCertificate({
                userCertificateId:i,
                userId: i,
                certificateType:0,
                certificateImageUrl:"",
                certificatePDFUrl:"",
                certificateEntityId:0,
                issuingAuthority:"",
                courseAccreditationName: "",
                metaData:""
            }));
        }
        return mockCertificates;
    },
    refreshWidgetTopBarRender:function(){
        var onRender={
            showViewAll:this.state.userCertificates.length>0,
            additionalItemsToRender:[this.renderSort(),this.renderFilter(),this.renderCertificateAddButton()]
        };
        this.props.onRendered(onRender);
    },
    renderSort:function(){
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
		var issuedByAsc={
            value:"issuingAuthority",
            label:S.getLocaleText("learnerCertificates.sortOptions.issuingAuthority")
        },
        issuedByDesc={
            value:"issuingAuthority_Desc",
            label:S.getLocaleText("learnerCertificates.sortOptions.issuingAuthority_Desc")
        },
        issuedOn={
            value:"issuedOn",
            label:S.getLocaleText("learnerCertificates.sortOptions.issuedOn")
        },
        issuedOnDesc={
            value:"issuedOn_Desc",
            label:S.getLocaleText("learnerCertificates.sortOptions.issuedOn_Desc")
        },
        expiryDate={
            value:"validUntil",
            label:S.getLocaleText("learnerCertificates.sortOptions.validUntil")
        },
        expiryDateDesc={
            value:"validUntil_Desc",
            label:S.getLocaleText("learnerCertificates.sortOptions.validUntil_Desc")
        },
        alphabeticalOrder={
            value:"courseAccreditationName",
            label:S.getLocaleText("learnerCertificates.sortOptions.courseAccreditationName")
        },
        alphabeticalOrderDesc={
            value:"courseAccreditationName_Desc",
            label:S.getLocaleText("learnerCertificates.sortOptions.courseAccreditationName_Desc")
        };

        var selectedSortType=this.state.selectedSortType ? this.state.selectedSortType.value : null;

        var sortOptions=[
            selectedSortType==="issuingAuthority" ? issuedByDesc : issuedByAsc,
            selectedSortType==="issuedOn" ? issuedOnDesc : issuedOn,
            selectedSortType==="validUntil" ? expiryDateDesc : expiryDate,
            selectedSortType==="courseAccreditationName" ? alphabeticalOrderDesc : alphabeticalOrder
        ];
        if (this.props.isDashboardView) {
            return <DisprzSort 
            uniqueId={1741344304011} 
            ctrCls={"dashboard-certificates"}
            menuCtrCls={"dashboard-sort-menu"}
            items={this.getSortItemsForDashboard()}
            by={this.state.selectedSortTypeDashboard}
            order={this.state.selectedSortOrder}
            onSort={this.selectSortTypeForDashboard}/>
        }
        return (
            <div className="learner-sort-ctr" key="learner-certificates-sort">
                <AppIcon ctrCls="sort-icon" iconCls="sort-down-icon-18" isNewIcon={true} />
                <SelectControl className={"learner-sort-dropdown learner-certificates-sort"}
                                   value={this.state.selectedSortType}
                                   options={sortOptions}
                                   onChange={this.selectSortType}
                                   clearable={false}
                                   searchable={false}
                                   aria-expanded={false}
                                   disabled={isLoading}
                                   placeholder={S.getLocaleText("common.sortByPlaceHolder")}
                                   />
            </div>

        );
    },

    getSortItemsForDashboard: function(){
        let sortOptions = [
            {
                label:S.getLocaleText("learnerCertificates.sortOptions.issuingAuthority"),
                id: "issuingAuthority",
                asc: {
                    label: S.getLocaleText("learnerCertificates.sortOptions.issuingAuthority"),
                    id: "issuingAuthorityAsc"
                },
                desc: {
                    label: S.getLocaleText("learnerCertificates.sortOptions.issuingAuthority_Desc"),
                    id: "issuingAuthorityDesc"
                }
            },
            {
                label:S.getLocaleText("learnerCertificates.sortOptions.issuedOn"),
                id: "issuedOn",
                asc: {
                    label: S.getLocaleText("learnerCertificates.sortOptions.issuedOn"),
                    id: "issuedOnAsc"
                },
                desc: {
                    label: S.getLocaleText("learnerCertificates.sortOptions.issuedOn_Desc"),
                    id: "issuedOnDesc"
                }
            },
            {
                label:S.getLocaleText("learnerCertificates.sortOptions.validUntil"),
                id: "validUntil",
                asc: {
                    label: S.getLocaleText("learnerCertificates.sortOptions.validUntil"),
                    id: "validUntilAsc"
                },
                desc: {
                    label: S.getLocaleText("learnerCertificates.sortOptions.validUntil_Desc"),
                    id: "validUntilDesc"
                }
            },
            {
                label:S.getLocaleText("learnerCertificates.sortOptions.courseAccreditationName"),
                id: "courseAccreditationName",
                asc: {
                    label:S.getLocaleText("learnerCertificates.sortOptions.courseAccreditationName"),
                    id: "courseAccreditationNameAsc"
                },
                desc: {
                    label:S.getLocaleText("learnerCertificates.sortOptions.courseAccreditationName_Desc"),
                    id: "courseAccreditationNameDesc"
                }
            }
        ]
        return sortOptions;
    },

    selectSortType:function(selectedType){
        let me = this;
        me.setState({
            selectedSortType:selectedType
        },me.refreshWidgetTopBarRender);
    },

    selectSortTypeForDashboard: function(sortItem, sortOrder) {
        let me = this;
        let sortItemType = {"value":null}
        sortItemType.value = sortOrder === 'asc' ? sortItem : sortItem + "_Desc";
        this.setState({
            selectedSortType: sortItemType,
            selectedSortTypeDashboard: sortItem,
            selectedSortBy: sortItem,
            selectedSortOrder: sortOrder,
        },me.refreshWidgetTopBarRender);
    },

    renderFilter:function(){
        return (<SkilltronUI.util.ModalGroupedFilter
        ctrCls={"learner-certificates-filter-ctr hide"}
        key="learner-certificates-filter"
        user={this.props.user}
        userContext={this.props.userContext}
        filterOptions={this.filterOptions}
        onFilterUpdate={this.onFilterUpdate}
        onFilterApply={this.onFilterApply}
        isFilterApplied={this.state.isFilterApplied}
        selectedFilters={this.state.selectedFilters}
        filterSections={this.getFilterSectionsAsObjects()}
        filterTitle={S.getLocaleText("learnerCertificates.filterOptions.filterTitle")}
        />);
    },
    renderCertificateAddButton:function(){
        var addCertificateBtn = "";
        if(this.props.user.canAddCertificate()) {
            addCertificateBtn = (<AppButton buttonCls="add-certificate-btn"
                                            buttonLabel={S.getLocaleText("learnerCertificates.addCertificateForm.addCertificateButton")}
                                            clickHandler={this.showCertificateAddForm}
            />);
        }
        return addCertificateBtn;
    },
    renderCertificateAddForm:function(){
        return (
            <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay add-certificate-overlay">
                <SkilltronUI.view.corporate.certificates.AddCertificateForm
                    ctrCls="admin-certificate-add"
                    user={this.props.user}
                    userContext={this.props.userContext}
                    onFormClose={this.closeAddCertificateForm}
                    onSaveCertificate={this.getUserCertificates}
                    />
             </SkilltronUI.util.LocalizedOverlay>
        );
    },
    showCertificateAddForm:function(){
        this.setState({
            showCertificateAddForm:true
        });
    },
    closeAddCertificateForm:function(){
        this.setState({
            showCertificateAddForm:false
        });
    },
    onFilterUpdate:function(selectedFilters){
        var isFilterApplied=Object.keys(selectedFilters).length>0;
        this.setState({
            selectedFilters:selectedFilters,
            isFilterApplied:isFilterApplied
        },this.refreshWidgetTopBarRender);
    },
    onFilterApply:function(){
        var isFilterApplied=Object.keys(this.state.selectedFilters).length>0;
        this.setState({
            isFilterApplied:isFilterApplied
        });
        this.saveSelectedFiltersInSession(this.state.selectedFilters)
    },
    getFilterSectionsAsObjects:function(){
        var filterSections=[
            {
                sectionId:"certificateType",
                title:S.getLocaleText("learnerCertificates.filterOptions.certificateType")
            },
            {
                sectionId:"issuingAuthority",
                title:S.getLocaleText("learnerCertificates.filterOptions.issuingAuthority")
            },
            {
                sectionId:"issuedOn",
                title:S.getLocaleText("learnerCertificates.filterOptions.issuedOn")
            },
            {
                sectionId:"validUntil",
                title:S.getLocaleText("learnerCertificates.filterOptions.validUntil")
            }
        ];
        return filterSections;

    },
    setFilterOptionsAndMapToCertificates:function(){
        var filterOptions=[];
        var certificates=[].concat(this.state.userCertificates);
        var filterTracking={};
        var dateEnum=Skilltron.model.DateFilterOptionTypes;

        certificates.forEach(function(certificate){
            var issuedOnDiffInMonths=moment(certificate.getIssuedOn()).diff(moment(),'months');
            var isValidityNull=certificate.getValidUntil()===null;
            var validTillDiffInMonths=moment(certificate.getValidUntil()).diff(moment(),'months');
            var validTillDiffInYears=moment(certificate.getValidUntil()).diff(moment(),'years');
            var issuingAuthority=certificate.getIssuingAuthority();
            certificate.applicableFilters=[];

            this.checkFilterOptionAndAppendToCertificate(certificate,{
                filterSection:"certificateType",
                filterValue:Skilltron.model.UserCertificate.CertificateTypes.INTERNAL,
                filterName:"Internal",
                conditionToCheck:certificate.getCertificateType()===Skilltron.model.UserCertificate.CertificateTypes.INTERNAL
            },filterTracking,filterOptions);

            this.checkFilterOptionAndAppendToCertificate(certificate,{
                filterSection:"certificateType",
                filterValue:Skilltron.model.UserCertificate.CertificateTypes.EXTERNAL,
                filterName:"External",
                conditionToCheck:certificate.getCertificateType()===Skilltron.model.UserCertificate.CertificateTypes.EXTERNAL
            },filterTracking,filterOptions);

            this.checkFilterOptionAndAppendToCertificate(certificate,{
                filterSection:"issuingAuthority",
                filterValue:issuingAuthority,
                filterName:issuingAuthority==="disprz-platform" ? this.props.user.getUserCertificateIssuingAuthority() : issuingAuthority,
                conditionToCheck:Boolean(issuingAuthority)
            },filterTracking,filterOptions);

            this.checkFilterOptionAndAppendToCertificate(certificate,{
                filterSection:"issuedOn",
                filterValue:dateEnum.LAST_MONTH,
                filterName:"Last One Month",
                conditionToCheck:issuedOnDiffInMonths===-1
            },filterTracking,filterOptions);

            this.checkFilterOptionAndAppendToCertificate(certificate,{
                filterSection:"issuedOn",
                filterValue:dateEnum.LAST_6_MONTHS,
                filterName:"Last 6 Months",
                conditionToCheck:issuedOnDiffInMonths>=-6 && issuedOnDiffInMonths<=0
            },filterTracking,filterOptions);

            this.checkFilterOptionAndAppendToCertificate(certificate,{
                filterSection:"issuedOn",
                filterValue:dateEnum.LAST_YEAR,
                filterName:"Last One Year",
                conditionToCheck:issuedOnDiffInMonths>=-12 &&  issuedOnDiffInMonths<= 0
            },filterTracking,filterOptions);

            this.checkFilterOptionAndAppendToCertificate(certificate,{
                filterSection:"issuedOn",
                filterValue:dateEnum.GREATER_THAN_1_YEAR,
                filterName:"> than 1 year",
                conditionToCheck:issuedOnDiffInMonths<=-12 && issuedOnDiffInMonths<=0
            },filterTracking,filterOptions);

            this.checkFilterOptionAndAppendToCertificate(certificate,{
                filterSection:"validUntil",
                filterValue:dateEnum.THIS_MONTH,
                filterName:"This Month",
                conditionToCheck:!isValidityNull && validTillDiffInMonths===0
            },filterTracking,filterOptions);

            this.checkFilterOptionAndAppendToCertificate(certificate,{
                filterSection:"validUntil",
                filterValue:dateEnum.NEXT_MONTH,
                filterName:"Next One Month",
                conditionToCheck:!isValidityNull && validTillDiffInMonths===1
            },filterTracking,filterOptions);

            this.checkFilterOptionAndAppendToCertificate(certificate,{
                filterSection:"validUntil",
                filterValue:dateEnum.NEXT_6_MONTHS,
                filterName:"Next 6 Months",
                conditionToCheck:!isValidityNull && validTillDiffInMonths>=0 && validTillDiffInMonths<=6
            },filterTracking,filterOptions);


            this.checkFilterOptionAndAppendToCertificate(certificate,{
                filterSection:"validUntil",
                filterValue:dateEnum.NEXT_YEAR,
                filterName:"Next One Year",
                conditionToCheck:!isValidityNull && validTillDiffInYears>=1 && validTillDiffInYears<2
            },filterTracking,filterOptions);

            this.checkFilterOptionAndAppendToCertificate(certificate,{
                filterSection:"validUntil",
                filterValue:dateEnum.GREATER_THAN_1_YEAR,
                filterName:"> than 1 year",
                conditionToCheck:!isValidityNull && validTillDiffInYears>1
            },filterTracking,filterOptions);

            this.checkFilterOptionAndAppendToCertificate(certificate,{
                filterSection:"validUntil",
                filterValue:"noExpiry",
                filterName:"No expiry",
                conditionToCheck:isValidityNull
            },filterTracking,filterOptions);

        },this);
        //filterTracking and filterOptions are mutated by calls to this.checkFilterOptionAndAppendToCertificate
        filterOptions.forEach(function(option){
            option.filterCount=filterTracking[option.filterUniqueKey];
        });
        this.filterOptions=filterOptions;
        this.setState({
            userCertificates:certificates
        });
    },
    checkFilterOptionAndAppendToCertificate:function(certificate,options,filterTracker,filterOptions){
        var filterSection=options.filterSection, filterName=options.filterName,conditionToCheck=options.conditionToCheck,
        filterValue=options.filterValue;
        if(conditionToCheck){
            var filterOptionUniqueKey=this.getFilterOptionUniqueKey(filterSection,filterValue);
            if(!filterTracker[filterOptionUniqueKey]){
                filterOptions.push({
                    filterSection:filterSection,
                    filterName:filterName,
                    filterValueId:filterValue,
                    filterUniqueKey:filterOptionUniqueKey
                });
                certificate.applicableFilters.push(filterOptionUniqueKey);
                filterTracker[filterOptionUniqueKey]=1;
            }else{
                filterTracker[filterOptionUniqueKey]++;
                certificate.applicableFilters.push(filterOptionUniqueKey);
            }
        }
    },
    renderFullScreenLoadingView () {
        return <div className="certificate-loading-screen">
            <img src="Images/illustrations/certification-loader.gif" alt="Loading Image"/>
            <p>{S.getLocaleText("learnerCertificates.fetchingYourCertificate")}</p>
        </div>
    },
    getFilterOptionUniqueKey:function(section,value){
        return section+"_"+value;
    },
    renderLearnerCertificatesListing:function(isLoading){
        var certificatesToRender = isLoading ? this.getMockCertificatesToRender() : this.getFilteredAndSortedCertificates();
        var certificateList=certificatesToRender.map(function(certificate, index){
            return this.renderCertificateCard(certificate,isLoading, index);
        },this);
        if(this.props.isFullScreen){
            return isLoading ? this.renderFullScreenLoadingView() : this.renderCertificatesInFullScreen(certificateList);
        }
        return (
            <div className={"learner-certificates-listing-container {0}".format(this.props.ctrCls)}>
                {this.state.certificateToShow ? this.renderCertificateImage() : ""}
                <SkilltronUI.util.HorizontalScroller>
                    <div className="learner-certificates-listing">
                        {certificateList}
                    </div>
                </SkilltronUI.util.HorizontalScroller>
                {this.state.showCertificateAddForm && this.renderCertificateAddForm()}
            </div>
        );;

    },
    renderCertificatesInFullScreen:function(certificateList){
        return (
            <div className={"learner-certificates-listing-container is-fullscreen {0}".format(this.props.ctrCls)}>
                {this.state.certificateToShow ? this.renderCertificateImage() : ""}
                {!this.props.isDashboardView && <div className="certificate-controls">
                    {this.renderFilter()}
                    {this.renderSort()}
                    {this.renderCertificateAddButton()}
                </div>}
                <Scrollbars>
                    <div className="learner-certificates-listing is-fullscreen">
                        {certificateList}
                    </div>

                </Scrollbars>
                {this.state.showCertificateAddForm && this.renderCertificateAddForm()}
            </div>
        )
    },
    renderCertificateImage:function(){
        var certificate=this.state.certificateToShow;
        return (
            <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay certificate-large-view-overlay">
                <div className="certificate-large-view-ctr">
                    <AppButton
                        buttonCls="popup-close"
                        buttonIconCls="corp-close-icon"
                        clickHandler={this.closeCertificate}
                        isNewIcon
                    />
                    <div className="certificate-img-ctr">
                        <SkilltronUI.util.SlickImage ctrCls="large-certificate-img" imageUrl={certificate.getImageUrl()} />
                    </div>
                    <div className="buttons-ctr">
                        <AppButton
                            buttonIconCls={"icon-share2"}
                            isNewIcon={true}
                            buttonCls="secondary-button linkedIn-share"
                            buttonLabel="learnerCertificates.certificatesView.linkedinShareLabel"
                            clickHandler={this.shareWithLinkedIn}
                        />
                        <AppButton
                            buttonLabel="common.downloadButton"
                            clickHandler={this.downloadCertificate}
                        />
                    </div>
                </div>
            </SkilltronUI.util.LocalizedOverlay>
        );
    },
    downloadCertificate:function(){
        window.open(this.state.certificateToShow.getPDFUrl());
    },

    shareWithLinkedIn(){
        const {
            certificateImageUrl,
            issuingAuthority,
            courseAccreditationName,
            issuedOn,
            validUntil,
            userCertificateId
        } = this.state.certificateToShow;
        const issuedMonth = issuedOn? moment(issuedOn).month()+1: null;
        const issuedYear = issuedOn? moment(issuedOn).year(): null;
        const expiredMonth = validUntil ? moment(validUntil).month()+1: null;
        const expiredYear = validUntil ? moment(validUntil).year(): null;
        const issuingOrganization = issuingAuthority==="disprz-platform" ? this.props.user.getUserCertificateIssuingAuthority() : issuingAuthority;
        ShareHelper.ShareInLinkedIn(certificateImageUrl,courseAccreditationName,issuingOrganization,issuedYear,issuedMonth,expiredYear,expiredMonth,userCertificateId);
    },

    closeCertificate:function(){
        this.setState({
            certificateToShow:null
        });
    },
    getFilteredAndSortedCertificates:function(){
        var userCertificates=this.state.userCertificates;
        var certificatesToSend=userCertificates;
        if(this.state.isFilterApplied){
            certificatesToSend=this.getFilteredCertificates();
        }
        if(certificatesToSend.length>0 && this.state.selectedSortType){
            certificatesToSend=this.sortBasedOnSelection(certificatesToSend);
        }
        return certificatesToSend;
    },
    getFilteredCertificates:function(){
        var userCertificates=this.state.userCertificates;
        var filteredCertificates=[];
        userCertificates.forEach(function(certificate){
            if(this.isCertificateValidInAtleastOneOfEachSection(certificate)){
                filteredCertificates.push(certificate);
            }
        },this);
        return filteredCertificates;

    },
    isCertificateValidInAtleastOneOfEachSection:function(certificate){
        var selectedFilters=this.state.selectedFilters;
        var selectedFilterSections=Object.keys(selectedFilters);
        var isValid=false;
        if(certificate.applicableFilters.length===0){
            return isValid;
        }
        for(var i=0;i<selectedFilterSections.length;i++){
            var section=selectedFilterSections[i];
            var certificateFilters=this.getSectionsAndValuesOfCertificate(certificate);
            if(certificateFilters.hasOwnProperty(section)){
                isValid=selectedFilters[section].filter(function(selectedValue){
                    return certificateFilters[section].includes(selectedValue.value.toString());
                }).length>0;
                if(!isValid){
                    return false;
                }
            }else{
                return false;
            }
        }
        return isValid;
    },
    getSectionsAndValuesOfCertificate:function(certificate){
        var sectionsAndValuesOfCertificate=certificate.applicableFilters.reduce(function(acc,filterKey){
            var filterDecodeKey=filterKey.split('_');
            var section=filterDecodeKey[0];
            var value=filterDecodeKey[1];
            if(acc[section]){
                acc[section].push(value);
            }else{
                acc[section]=[value];
            }
            return acc;
        },{});
        return sectionsAndValuesOfCertificate;
    },
    sortBasedOnSelection:function(certificates){
        var sortField=this.state.selectedSortType.value;
        var orderBy="asc";
        var valuesWithOrder=sortField.split("_");
        if(valuesWithOrder.length===2){
            sortField=valuesWithOrder[0];
            orderBy=valuesWithOrder[1].toLowerCase();
        }
        var compareFn=this.getSortCompareFunction(sortField,orderBy);

        return certificates.sort(compareFn);
    },
    getSortCompareFunction:function(field,orderBy){
        orderBy=orderBy || "asc";
        return function(a,b){
            var fieldOne=a[field],fieldTwo=b[field];
            if(typeof fieldOne==="string"){
                fieldOne=fieldOne.toLowerCase();
            }
            if(typeof fieldTwo==="string"){
                fieldTwo=fieldTwo.toLowerCase();
            }
            if(orderBy==="asc"){
                return fieldOne > fieldTwo ? 1  : fieldOne===fieldTwo ? 0 : -1;
            }else{
                return fieldOne > fieldTwo ? -1  : fieldOne===fieldTwo ? 0 : 1;
            }
        }
    },
    renderCertificateCard:function(certificate,isLoading, index){
        var loadingAnimCls=isLoading ? "show-loading-animation" : "";
        var uniqueId = `${this.getUniqueId()}-certificate-card-${certificate.certificateEntityId}`
        var labelWithSpan=function(label){ return <span className="certificate-label">{label}</span>};
        var onClick=this.showCertificate.bind(null,certificate);
        var nonClickableCls="";
        if(!certificate.getImageUrl()){
            onClick= Utils.emptyFn;
            nonClickableCls="non-clickable";
        }
        var issuedBy=certificate.getIssuingAuthority();
        if(issuedBy==="disprz-platform"){
            issuedBy=this.props.user.getUserCertificateIssuingAuthority();
        }
        
        return (
            <div className={"certificate-card item-differentiator {0}".format(nonClickableCls)} key={index} onClick={onClick} data-dz-unique-id={uniqueId}>
                { this.renderCertificateHeader(loadingAnimCls, certificate, isLoading, uniqueId)}
                {this.props.isDashboardView ? this.renderTextContent(loadingAnimCls, certificate,isLoading, issuedBy, uniqueId) : <div className="text-content-ctr">
                    {certificate.getIssuingAuthority() &&
                    <div className={"text-field issued-by {0}".format(loadingAnimCls)}>
                        {!isLoading && labelWithSpan(S.getLocaleText("learnerCertificates.certificatesView.issuedByLabel"))}
                        <div className = "text-field-data">
                        {" : {0}".format(issuedBy)}
                        </div>
                    </div>}
                    <div className={"text-field issued-on {0}".format(loadingAnimCls)}>
                        {!isLoading && labelWithSpan(S.getLocaleText("learnerCertificates.certificatesView.issuedOnLabel"))}
                        {" : {0}".format(moment(certificate.getIssuedOn()).format("MMM Do, YYYY"))}
                    </div>
                    {certificate.getValidUntil() &&
                    <div className={"text-field valid-till {0}".format(loadingAnimCls)}>
                        {!isLoading && labelWithSpan(S.getLocaleText("learnerCertificates.certificatesView.validTillLabel"))}
                        {": {0}".format(certificate.getValidUntil() ? moment(certificate.getValidUntil()).format("MMM Do, YYYY") : "-" )}
                    </div>}
                    {!certificate.getIssuingAuthority() &&
                    <div className={"text-field certificate-type {0}".format(loadingAnimCls)}>
                        {!isLoading && labelWithSpan(S.getLocaleText("learnerCertificates.certificatesView.certificateTypeLabel"))}
                        {" : {0}".format(certificate.getCertificateTypeAsText())}
                    </div>}
                </div>}
            </div>
        );
    },

    renderTextContent: function(loadingAnimCls, certificate, isLoading, issuedBy, uniqueId) {
        var labelWithSpan=function(label, key){ return <span className="certificate-label" data-dz-unique-id={key}>{label}</span>};
        return (<div className="text-content-ctr" >
            <div className="issued-details-container">
                <div className={"text-field issued-by {0}".format(loadingAnimCls)} data-dz-unique-id={`${uniqueId}-issued-by`}>
                    {!isLoading && labelWithSpan(S.getLocaleText("learnerCertificates.certificatesView.issuedByLabel"), `${uniqueId}-certifacte-label`)}
                    <div className = "text-field-data" data-dz-unique-id={`${uniqueId}-certificate-issued-value`}>
                    {" : {0}".format(issuedBy)}
                    </div>
                </div>
                <div className={"text-field issued-on {0}".format(loadingAnimCls)}>
                    {!isLoading && labelWithSpan(S.getLocaleText("learnerCertificates.certificatesView.issuedOnLabel"), `${uniqueId}-issued-on`)}
                    {" : {0}".format(moment(certificate.getIssuedOn()).format("MMM Do, YYYY"))}
                </div>
            </div>
            <div className="other-details-container">
                <div className={"text-field valid-till {0}".format(loadingAnimCls)}>
                    {!isLoading && labelWithSpan(S.getLocaleText("learnerCertificates.certificatesView.validTillLabel"), `${uniqueId}-valid-until`)}
                    {": {0}".format(certificate.getValidUntil() ? moment(certificate.getValidUntil()).format("MMM Do, YYYY") : "-" )}
                </div>
                <div className={"text-field certificate-type {0}".format(loadingAnimCls)}>
                    {!isLoading && labelWithSpan(S.getLocaleText("learnerCertificates.certificatesView.certificateTypeLabel"), `${uniqueId}-certificate-type-label`)}
                    {" : {0}".format(certificate.getCertificateTypeAsText())}
                </div>
            </div>
        </div>);
    },

    renderCertificateHeader: function(loadingAnimCls, certificate, _, uniqueId) {
        const { isDashboardView } = this.props;
        return (
            <div className={isDashboardView ? 'certificate-header-container' : "certificate-old-header"} data-dz-unique-id={`${uniqueId}-certificate-header`}>
                <img className="certificate-badge" data-dz-unique-id={`${uniqueId}-certificate-badge`} src="Images/illustrations/CompletionBadge.svg" />
                <div data-dz-unique-id={`${uniqueId}-certificate-name`} className={`${isDashboardView ? 'certificate-name-container': 'certificate-img-container'} ${loadingAnimCls}`}>
                    {certificate.getCourseAccreditationName()}
                </div>
            </div>
        );
    },

    showCertificate:function(certificate){
        this.setState({
            certificateToShow:certificate
        });
    },

    getUniqueId: function () {
        return `learner-certificate-view-1743657746538`
    }

});

const mapStateToProps = (state) => {
    const { fromTimePeriod,toTimePeriod,selectedFilterValue } = state.learningProgressWidgetReducer;
    return {
        userCertificates: state.CertificateReducer.userCertificates,
        fromTimePeriod,
        toTimePeriod,
        selectedFilterValue
    }
}

const mapDispatchToProps = (dispatch) => {
    return {
        getAllUserCertificates: (payload) => dispatch(getAllUserCertificates(payload)),
    }
}

SkilltronUI.view.corporate.certificates.LearnerCertificatesView = connect(mapStateToProps,mapDispatchToProps)(withUniqueId(LearnerCertificatesView));
