import CorporateUserConfirmationAlertV2 from "../../components/CorporateUserConfirmationAlertV2";
import LearningTeamCoachMark from "./LearningTeamCoachMark";
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");
import { BrowserStorageItems } from "../../AppHelper";
import { isAdministrator } from "../../model/user/User";
import SearchBarForWidget from "../corporate/SearchBarForWidget";
import DisprzChip from "../../components/disprz-components/DisprzChip/DisprzChip";
import withUniqueId from "../../components/hoc/uniqueIdForComponents/withUniqueId";

const LearningTeamListingView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        userContext: React.PropTypes.number,
        user: React.PropTypes.object,
        ctrCls: React.PropTypes.string,
        isApplicableForContentAssignment: React.PropTypes.bool,
        hideBackButton: React.PropTypes.bool,
        onRendered:React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            isApplicableForContentAssignment: false,
            hideBackButton: false,
            onRendered:Utils.emptyFn
        };
    },
    getInitialState: function () {
        return {
            myTeamsListing: [],
            currentFilterValue:[this.filterValue.MY_TEAMS], //intially filter to  MyTeams
            currentTeam: null,
            isInProgress: false,
            searchText:"",
            previousSearchText:"",
            showDisableConfirmation: false,
            showDeleteConfirmation: false,
            myTeamCount:0,
            otherTeamCount:0,
            pendingForMyApprovalCount:0,
            isDataLoading:false,
            shouldShowCoachMark:false
        };
    },
    
    componentDidMount: function () {
        this.getTeams();
    },

    getTeams: function (toResetOffset = false) {
        var me = this;
        me.setState({
            fetchingNewTeams:true,
            isDataLoading:true
        });
        var queryParams = {
            searchText: this.state.searchText,
            limit:20,
            offset: toResetOffset ? 0 : this.state.myTeamsListing.length,
            fetchContentAssignmentTeams: this.props.isApplicableForContentAssignment
        };
        var params =Skilltron.app.AppHelper.getJoinQueryString(queryParams);
        params += this.state.currentFilterValue.map(filter => `&teamMembershipStatus=${filter}`).join('');
        var myTeamsListing=[];
        var currentUserId =me.props.user.userId;
        var apiToCall = "api/teams?{0}".format(params);
        var getTeamsDetailsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(apiToCall),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var teamData = JSON.parse(responseText);
                const {user, userContext} = me.props;
                var isDashboardView = (user.isLearnerDashboardEnabled() && userContext === Skilltron.app.AppHelper.UserContexts.LEARNER);
                
                if(teamData.teams.length>0){
                    if(queryParams.offset!==0){
                        myTeamsListing = me.state.myTeamsListing;
                    }
                    teamData.teams.forEach(function (teamItem,i) {
                        var team = new Skilltron.model.LearningTeam(teamItem);
                        team.pendingRequests = teamItem.membershipApprovalPendingRequestCount;
                        team.memberCount=teamItem.enrolledTeamMemberCount;
                        if((teamItem.memberDetails.length>0 && teamItem.memberDetails[0].memberStatus===Skilltron.model.LearningTeam.TeamMemberStatus.ENROLLED) || teamItem.teamCreatedBy===currentUserId){
                            team.isRecommended=false;
                        }
                        else{
                            team.isRecommended=true;
                        }
                        if(teamItem.memberDetails.length>0 && teamItem.memberDetails[0].memberStatus===Skilltron.model.LearningTeam.TeamMemberStatus.INVITED){
                            team.isInvited=true;
                        }
                        else{
                            team.isInvited=false;
                        }
                        if(teamItem.memberDetails.length>0 && teamItem.memberDetails[0].memberStatus===Skilltron.model.LearningTeam.TeamMemberStatus.REQUESTED){
                            team.isRequested=true;
                        }
                        else{
                            team.isRequested=false;
                        }
                        myTeamsListing.push(team);
                        
                    });
                }
                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    fetchingNewTeams:false,
                    myTeamsListing: myTeamsListing,
                    myTeamCount:teamData.myTeamCount,
                    otherTeamCount:teamData.otherTeamCount,
                    pendingForMyApprovalCount:teamData.pendingForMyApprovalCount,
                    totalTeamCount:teamData.totalTeamCount,
                    isDataLoading:false,
                    shouldShowCoachMark: me.shouldRenderCoachMark(teamData.myTeamCount)
                });
                if(isDashboardView)
                    me.renderHeaderInFullScreenForDashboard();
            }
        });
        getTeamsDetailsOperation.submitRequest({
            scope: this,
            errorHandler: (status, statusText, responseText) => {
                const response = JSON.parse(responseText || "{}");
                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                    fetchingNewTeams:false,
                    isDataLoading:false
                });
                if (response?.errorCode === "ACCESS_DENIED_MANAGE_TEAMS") {
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("common.accessDeniedErrorMessage")
                    });
                }
            }
        });
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("learningTeams.listing.fetchInProgress");
        return this.getCenteredMessageDisplay("fetching-message " + this.props.ctrCls, message, true);
    },

    showEmptyData: function () {
        return (
            <div className={"row full-height courses-view team-listing " + this.props.ctrCls}>
                <div className="team-row full-height">
                    <div className={"teams-header-ctr text-uppercase hidden-xs "}>
                        {this.getAddTeamButton()}
                    </div>
                    <SkilltronUI.util.EmptyDataView
                        displayMsg={S.getLocaleText("learningTeams.listing.emptyMessage")}
                        iconCls="icon-peers"
                        ctrCls="empty-teams single-view"
                        displayAddBtn={false}
                    />
                </div>
            </div>
        );
    },

    showData: function () {
        var toRender="";
        const {hideBackButton, user, userContext}  = this.props;
        const isDashboardView = (user.isLearnerDashboardEnabled() && userContext === Skilltron.app.AppHelper.UserContexts.LEARNER);
        const backBtn = !hideBackButton 
                        ?
                        <AppButton 
                            buttonCls="back-button" 
                            buttonLabel={S.getLocaleText("common.goBack")} 
                            buttonIconCls="icon-right-chevron"
                            clickHandler={this.goBack}/>
                        : 
                        '';
        if(this.state.myTeamsListing.length>0){
            toRender=this.renderTeamList();
        }
        else if(this.state.isDataLoading){
            toRender=<SkilltronUI.util.EmptyDataView ctrCls={""} iconCls={""}
                        displayMsg={S.getLocaleText("learningTeams.fetchingUsersLabel")}/>;
        }
        else if(this.state.searchText!=="" && this.state.myTeamsListing.length===0){
            toRender=<SkilltronUI.util.EmptyDataView
                iconCls={""}
                ctrCls="empty-teams single-view"
                displayMsg={S.getLocaleText("learningTeams.listing.noSearchResultLabel")}
                imageUrl="Images/buzz/no-result.svg"/>;
        }
        else {
            const canDisplayAddButton = this.state.currentFilterValue.length > 0 ;
            var messageText= this.getAddTeamMessage();
            toRender=<SkilltronUI.util.EmptyDataView
                displayMsg={messageText}
                iconCls={""}
                displayAddBtn={canDisplayAddButton}
                onAdd={this.goToTeamsCreation}
                btnLabel={"learningTeams.listing.addATeamButton"}
                ctrCls="empty-teams single-view"
                imageUrl="Images/buzz/teams-yet-created.svg"/>;
        }
        var myLearningTeams = (
            <div className={"corp-learner skill-panel-container skill-panel-ctr team-panel-ctr position-relative"}>
                <div className={"skill-list course-list team-listing-container"} onScroll={this.onTeamScroll}>
                    {toRender}
                </div>
            </div>);

        return (<div className={"row full-height courses-view team-listing " + this.props.ctrCls}>
            {backBtn}
            <div className="team-row">
                {!isDashboardView && this.renderTeamsHeader()}
                <div className="col-xs-10 module-search-results-container">
                    {myLearningTeams}
                </div>
            </div>
        </div>)
    },

    renderTeamsHeader: function () {
        return (<div>
            <div className={"teams-header-ctr text-uppercase hidden-xs "}>
                <div className={"search-ctr"}>
                    {this.renderSearchForm()}
                </div>
                {this.getAddTeamButton()}
            </div>
            <div className="search-filter-facets-container col-xs-2">
                {this.getFilters()}
            </div>
        </div>);
    },

    renderHeaderInFullScreenForDashboard: function () {
        let me = this;
        var onRender={
            additionalItemsToRender:[this.renderTeamsHeaderForDashboard()],
            additionalItemsForHeaderToRender: [this.renderFilterForDashboard()]
        };
        me.props.onRendered(onRender);
    },

    renderTeamsHeaderForDashboard: function () {
        return (<div className="social-learning-additional-items">
            <div className="teams-search-addbutton-ctr">
                {this.renderSearchBar()}
                {this.getAddTeamButton()}
            </div>
        </div>);
    },

    onTeamScroll:function(){
        const {fetchingNewTeams,myTeamsListing,totalTeamCount} = this.state;
        
        if(!fetchingNewTeams && (myTeamsListing.length < totalTeamCount)){
            this.getTeams();
        }
    },

    getAddTeamMessage : function(){
        return  this.state.currentFilterValue.length > 0 
                ? 
                (
                    this.props.isApplicableForContentAssignment
                    ?
                    (
                        this.state.currentFilterValue.length === 1 && this.state.currentFilterValue[0] === this.filterValue.OTHER_TEAMS
                        ?
                        S.getLocaleText("learningTeams.listing.noTeamsDisplayMessage")
                        :
                        S.getLocaleText("learningTeams.listing.createTeamMessage")
                    )
                    :
                    S.getLocaleText("learningTeams.listing.addTeamMessage")
                ) 
                : 
                S.getLocaleText("learningTeams.listing.selectFilterMessage");
    },

    shouldRenderCoachMark: function(myteamCount){
        const shouldShowCoachMark = myteamCount === 0
        const isAdminView = isAdministrator(this.props.userContext);
        const isCoachMarkClosed = sessionStorage.getItem(BrowserStorageItems.IS_USER_TEAM_COACHMARK_CLOSED);
        return shouldShowCoachMark && isAdminView && !Number(isCoachMarkClosed);
    },

    closeCoachMark: function(){
        sessionStorage.setItem(BrowserStorageItems.IS_USER_TEAM_COACHMARK_CLOSED, 1);
        this.setState({
            shouldShowCoachMark: false
        })
    },

    renderCoachMarkHeader: function(){
        return <div className="coachmark-header">
            <img className="poster-img" src="Images/illustrations/create-team-coachmark-image.svg" alt="Popup Image"/>
            <AppButton buttonCls="close-button"
                       buttonIconCls="icon-popup-close"
                       isNewIcon={true}
                       clickHandler={this.closeCoachMark}/>
        </div>
    },

    renderCoachMarkBody: function(){
        return <div className="coachmark-body">
            <h5 className="heading">{S.getLocaleText("learningTeams.listing.createYourTeam")}</h5>
            <p className="description">{S.getLocaleText("learningTeams.listing.addTeamPopupText")}</p>
        </div>
    },

    renderCoachMarkFooter: function(){
        return <div className="coachmark-footer">
            <AppButton buttonCls="got-it-button" 
                       buttonLabel={S.getLocaleText("learningTeams.listing.gotItLbl")}
                       clickHandler={this.closeCoachMark}/>
        </div>
    },

    getCreateTeamCoachMark: function(){
        return <div className="create-team-coachmark">
            {this.renderCoachMarkHeader()}
            {this.renderCoachMarkBody()}
            {this.renderCoachMarkFooter()}
        </div>
    },

    getAddTeamButton: function () {           
        return <LearningTeamCoachMark 
            renderer={this.getCreateTeamCoachMark}
            shouldRenderCoachMark={this.state.shouldShowCoachMark}
        >
                <AppButton 
                    buttonCls="add-team-button" 
                    buttonLabel="learningTeams.listing.addTeamButton"
                    clickHandler={this.goToTeamsCreation}
                />
        </LearningTeamCoachMark>
    },

    renderFilterForDashboard: function () {
        const filterOptions = this.getFilterOptions();
        const teamsFilter = filterOptions.map(filter => {
            const isSelected = this.state.currentFilterValue.includes(filter.value);
            return (<DisprzChip 
                uniqueId={1742274112794}
                isSelected={isSelected}
                label={filter.label}
                onClick={() => {this.onFilterChange(filter)}}
                selectionType={"multi"}
                ctrCls={"social-filter-item"}
            />);
        });

        return (<div className="social-teams-filter-container">
            {teamsFilter}
        </div>);
    },

    onFilterChange: function (data) {
        var filters = this.state.currentFilterValue || [];
        var index = filters.indexOf(data.value);

        if (index === -1)
            filters = filters.concat([data.value]);

        else {
            filters = filters.filter(function (item) {
                return item !== data.value;
            });
        }
        this.setState({ 
            currentFilterValue: filters,
            myTeamsListing:[],
            isDataLoading: true
        }, () => {
            this.getTeams();
        });
    },

    getFilterOptions: function () {
        const {isApplicableForContentAssignment,user} = this.props;
        let options = [
            {
                count:this.state.myTeamCount,
                isSelectable: this.state.myTeamCount >= 0,
                label: "{0} ({1})".format(S.getLocaleText("corpLandPageView.myLearningTeamsTabText"),this.state.myTeamCount),
                value:this.filterValue.MY_TEAMS
            }
        ];
        if(!user.isRestrictedAdminUser() || !isApplicableForContentAssignment){
            options.push(
                {
                count:this.state.otherTeamCount,
                isSelectable: this.state.otherTeamCount >= 0,
                label: "{0} ({1})".format(S.getLocaleText("learningTeams.listing.otherTeamHeading"),this.state.otherTeamCount),
                value:this.filterValue.OTHER_TEAMS
            })
        }
        const pendingApprovalOption = {
            count:this.state.pendingForMyApprovalCount,
            isSelectable: this.state.pendingForMyApprovalCount >=0,
            label: "{0} ({1})".format(S.getLocaleText("learningTeams.listing.pendingMyApproval"),this.state.pendingForMyApprovalCount),
            value:this.filterValue.PENDING_APPROVAL
        };
        if(!isApplicableForContentAssignment)
        {
            options =[...options,pendingApprovalOption];
        }
        return options;
    },

    getFilters: function () {
        let selectedOptions = [], toRender= "";
        let options = this.getFilterOptions();
        this.state.currentFilterValue.forEach(function (item) {
            selectedOptions.push(options.find(function (opt) {
                return item === opt.value;
            }))
        });
        if(options.length > 1)
        {
            toRender =  <div className={"filter-options-container " + this.props.ctrCls}>
                            <div className="filter-heading">{S.getLocaleText("exploreView.resultsFilter.heading")}</div>
                            <SkilltronUI.util.FilterFacet
                                ctrCls={""}
                                titleCtrCls={""}
                                optionCtrCls={""}
                                title={S.getLocaleText("learningTeams.listing.filterForHeading")}
                                selectedOptions={selectedOptions}
                                options={options}
                                onSelectionChange={this.filterResults}
                            />
                        </div>
        }
        else
        {
            toRender =  <div className={"filter-options-container " + this.props.ctrCls}>
                            <div className="filter-heading">{S.getLocaleText("exploreView.resultsFilter.heading")}</div>
                            <div className="filter-name">{options[0].label}</div>
                        </div>
        }

        return toRender;
    },

    filterResults: function (opt) {
        var filters = opt.map(function (item) {
            return item.value
        });
        this.setState({
            currentFilterValue : filters,
            myTeamsListing:[],
            isDataLoading: true
        },function(){
            this.getTeams();
        });
    },


    goBack: function () {
        Skilltron.app.AppHelper.navigateToUrl("/l/landingpage/myteams");
    },

    backToSkillsListing: function () {
        var landingUrl = this.props.user.getProgramLandingPageUrl(0);
        Skilltron.app.AppHelper.navigateToUrl(landingUrl, true);
    },

    goToTeamsCreation: function () {
        sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.IS_USER_TEAM_COACHMARK_CLOSED, 1);
        const creationMode = this.props.isApplicableForContentAssignment ? Skilltron.model.TeamCreationTypes.ADMIN : Skilltron.model.TeamCreationTypes.TRAINER_OR_LEARNER ;
        sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, Skilltron.app.AppHelper.getCurrentHashPath());
        Skilltron.app.AppHelper.navigateToUrl(`/teams/create/${creationMode}`);
    },

    renderTeamList: function () {
        var teamsToRender = this.getTeamsListToShow();
        var teamList = teamsToRender.map(function (teamItem) {
            var uniqueId = `${this.getUniqueId()}-${teamItem.teamId}`;
            var deleteButton = "",actionButton = "",
                teamItemCls = "skill-container list-item team-item ",
                memberCount=teamItem.memberCount,
                clickMethod = this.displayTeam.bind(this, teamItem.teamId);
            if (teamItem.teamOwnerId === this.props.user.userId || teamItem?.isApplicableForContentAssignment()) {
                deleteButton = (<div className={"button-container"} data-dz-unique-id={`${uniqueId}-delete-btn`}>
                    <AppButton buttonIconCls="icon-trash" buttonCls={"secondary-button deletion-icon"}
                               clickHandler={(e)=>this.showTeamDeleteConfirmation(e,teamItem)}
                               tooltipText={S.getLocaleText("learningTeams.listing.deleteTeamBtnLabel")}
                               />
                </div>);
            }
            if(teamItem.isRecommended && !teamItem?.isApplicableForContentAssignment()) {
                if(teamItem.isInvited) {
                    actionButton = <div className="join-now-overlay" data-dz-unique-id={`${uniqueId}-action-btn`}>
                        <div className="overlay-content"><AppButton buttonLabel={S.getLocaleText("learningTeams.listing.acceptInvite")} buttonCls="action-button" /></div>
                    </div>
                }
                else if(!teamItem.isRequested){
                    actionButton = <div className="join-now-overlay" data-dz-unique-id={`${uniqueId}-action-btn`}>
                        <div className="overlay-content"><AppButton buttonLabel={S.getLocaleText("learningTeams.listing.joinNowButton")} buttonCls="action-button" /></div>
                    </div>
                }
            }
            var tag = this.getTeamTag(teamItem, `${uniqueId}-team-tag`);
            return (
                <li className={teamItemCls} key={teamItem.teamId} onClick={clickMethod} data-dz-unique-id={uniqueId}>
                    <SkilltronUI.util.SlickImage ctrCls="team-image" imageUrl={teamItem.teamImageUrl} uniqueId={`${uniqueId}-team-image`}/>
                    {tag}
                    <div className={"team-member-holder"}>
                        <div className="team-member-info">
                            <div className="member-count-container">
                                <AppIcon iconCls="icon-peers" ctrCls="member-icon"/>
                                <div className="team-member-count" data-dz-unique-id={`${uniqueId}-total-count`}>
                                    {memberCount === 1 ? S.getLocaleText("learningTeams.listing.membersWithCount.singular").format(memberCount):S.getLocaleText("learningTeams.listing.membersWithCount.plural").format(memberCount)}
                                </div>
                            </div>
                            {deleteButton}
                        </div>
                        <div className="team-title text-left" data-dz-unique-id={`${uniqueId}-team-name`} title={teamItem.name}>{teamItem.name}</div>
                        <div className="team-description text-left" data-dz-unique-id={`${uniqueId}-team-desc`} title={teamItem.description}>{teamItem.description}</div>
                    </div>
                    {actionButton}
                    {this.renderDeleteTeamConfirmation(teamItem.teamId)}
                </li>);
        }, this);
        if(teamList.length>0){
            return (
                <Scrollbars className="skill-list team-list ">
                    {teamList}
                </Scrollbars>
            );
        }
    },

    getTeamTag: function (item, uniqueId) {
        var tag = "";
        if (!item.isRecommended) {
            if (item.pendingRequests > 0) {
                tag = <SkilltronUI.util.AppTag uniqueId={uniqueId} title={"{0} {1}".format(item.pendingRequests,S.getLocaleText("learningTeams.listing.pendingRequests"))} />;
            } 
        }
        else if(item.teamOwnerId !== this.props.user.userId && item.isRequested) {
            tag = <SkilltronUI.util.AppTag uniqueId={uniqueId} title={S.getLocaleText("learningTeams.listing.awaitingApproval")} />;
        }
        return tag;
    },

    getTeamsListToShow: function () {
        var teamsList = [];
        teamsList = teamsList.concat(Object.assign([],this.state.myTeamsListing));
        return teamsList;
    },

    displayTeam: function (teamId) {
        Skilltron.app.AppHelper.navigateToUrl("/teams/{0}".format(teamId));
    },
    deleteTeam: function (e) {
        e.stopPropagation();
        this.setState({
            isInProgress: true
        }, function () {
            var teamData = this.state.currentTeam;
            var isMyTeam = teamData.isMyTeam(this.props.user.userId);
            Skilltron.app.AppHelper.hideUserAlert();
            Skilltron.app.AppHelper.showLoadingMask({
                text: S.getLocaleText("learningTeams.listing.deleteTeamInProgress").format(teamData.name)
            });
            var me = this;
            var deleteTeamRequest = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/team/deleteTeam/{0}").format(teamData.teamId),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (response) {
                    var isTeamDeleted = JSON.parse(response);
                    if (isTeamDeleted) {
                        var myTeams = me.state.myTeamsListing;
                        for (var i = 0; i < myTeams.length; i++) {
                            if (myTeams[i].teamId === teamData.teamId) {
                                myTeams.splice(i, 1);
                            }
                        }
                        me.setState(prevState => ({
                            myTeamsListing: myTeams,
                            totalTeamCount: prevState.totalTeamCount - 1,
                            myTeamCount: isMyTeam ? prevState.myTeamCount - 1 : prevState.myTeamCount,
                            otherTeamCount:  !isMyTeam ? prevState.otherTeamCount - 1 : prevState.otherTeamCount, 
                            currentTeam: null,
                            isInProgress: !prevState.isInProgress,
                            showDeleteConfirmation:false,
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                        }),()=> Skilltron.app.AppHelper.hideLoadingMask());
                    }
                }
            });
            deleteTeamRequest.submitRequest({
                scope: this,
                errorHandler: (status, statusText, responseText) => {
                    const response = JSON.parse(responseText || "{}");
                    if (response?.errorCode === "ACCESS_DENIED_MANAGE_TEAMS") {
                        Skilltron.app.AppHelper.showUserAlert({
                            messageText: S.getLocaleText("common.accessDeniedErrorMessage")
                        });
                    }
                }
            });
        });
    },
    showTeamDeleteConfirmation: function (e, teamData) {
        e.stopPropagation();
        this.setState({
            showDeleteConfirmation: true,
            currentTeam: teamData
        });
    },

    renderDeleteInProgressOverlay: function(){
        if (this.state.isInProgress) {
            return <SkilltronUI.util.LocalizedOverlay ctrCls={"progress-overlay"}>
                <div className="confirmation-alert">
                    {S.getLocaleText("learningTeams.listing.deleteTeamInProgress").format(this.state?.currentTeam?.name)}
                </div>
            </SkilltronUI.util.LocalizedOverlay>;
        }
    },

    renderDeleteTeamConfirmation: function (teamId) {
        const { currentTeam } = this.state;
        if (this.state.showDeleteConfirmation && currentTeam?.teamId === teamId) {
            const deleteTeam= S.getLocaleText("teamsView.deleteTeam").format(currentTeam?.name);
            return<SkilltronUI.util.LocalizedOverlay ctrCls={"user-alert-overlay"}> 
                <CorporateUserConfirmationAlertV2 ctrCls={"delete-team-popup alert-popup"}
                                                messageText={deleteTeam}
                                                onSubmit={this.deleteTeam} 
                                                onCancel={this.hideDeleteCofirmation}
                                                />
            </SkilltronUI.util.LocalizedOverlay>
        }
        return '';
    },

    hideDeleteCofirmation: function (e) {
        Skilltron.app.AppHelper.hideUserAlert();
        if (e) {
            e.stopPropagation();
        }
        this.setState({
            showDeleteConfirmation: false,
            currentTeam: null
        });
    },

    disableTeam: function (e) {
        e.stopPropagation();
        var me = this;
        this.setState({
            isInProgress: true
        }, function () {
            var disableTeamOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/team/updateTeamStatus/{0}/true".format(this.state.currentTeam.teamId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (responseText) {
                    var myTeams = me.state.myTeamsListing;
                    var teamToUpdate = myTeams.find(function (team) {
                        return team.teamId === me.state.currentTeam.teamId;
                    });
                    if (teamToUpdate) {
                        teamToUpdate.isDisabled = true;
                        me.setState({
                            myTeamsListing: myTeams
                        }, function () {
                            Skilltron.app.AppHelper.hideLoadingMask();
                            me.hideDisableConfirmation();
                        });
                    }
                }
            });
            disableTeamOperation.submitRequest();
        });
    },

    renderSearchBar: function () {
        return <SearchBarForWidget triggerSearch={this.onSearchTriggered} ctrCls={"social-widget-search"}/>
    },

    onSearchTriggered: function (e) {
        let searchText = e?.target?.value;
        let me = this;
        me.setState({
            searchText : searchText,
            myTeamsListing: [],
            isDataLoading : true
        }, () => {
            me.getTeams(true)
        });
    },

    renderSearchForm: function () {
        var searchButtonCls = this.state.searchText ? "" : "disabled";
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        var iconElement = isLoading ?
            <div className={"loading-container"}><div className="loading-spinner enabled-status"/></div> :
            <AppButton buttonCls={searchButtonCls + " search-icon"}
                       buttonIconCls={"icon-search"}
                       clickHandler={this.onSearch}/>;
        var clearIcon = this.state.searchText ?
            <AppButton buttonIconCls="icon-close-delete" buttonCls={"clear-icon"}
                       clickHandler={this.handleSearchClear}/> : "";
        return (
            <div className={"combined-input icon-correct team-search"}>
                <input type="text" className="combined-input-box"
                       ref="combinedInputRef" 
                       value={this.state.searchText}
                       onKeyDown={this.handleSearchKeyDown}
                       placeholder={S.getLocaleText("learningTeams.listing.searchForTeams")}
                       onChange={this.onSearchTextChange}/>
                {clearIcon}
                {iconElement}
            </div>);
    },

    handleSearchKeyDown: function (e) {
        if (e.keyCode === 13) { //enter
            this.onSearch();
        }
    },

    onSearch:function(){
        const {searchText,previousSearchText} = this.state;
        if(previousSearchText.trim() !== searchText.trim()){
            this.setState({
                myTeamsListing:[],
                previousSearchText: searchText,
                loadingState:SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
            },function(){
                this.getTeams();
            });
        }
    },

    handleSearchClear: function () {
        this.setState({
            searchText:"",
            myTeamsListing:[],
            loadingState:SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        },function(){
            this.getTeams();
        })
    },

    onSearchTextChange: function (e) {
        const searchText = e.target.value;
        this.setState({
          searchText: searchText,
          previousSearchText: searchText ? this.state.previousSearchText : searchText
        }, () => {
          if (!searchText) {
            this.getTeams(true);
          }
        });
      },

    getUniqueId: function() {
        return `learning-team-listing-view-1743656956015`
    },

    filterValue: {
        MY_TEAMS: 1,
        OTHER_TEAMS:2,
        PENDING_APPROVAL:3
    },
});

SkilltronUI.view.LearningTeamListingView = withUniqueId(LearningTeamListingView);