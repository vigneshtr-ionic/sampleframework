import Toast from "../../components/Toast";
import {trimText} from "../../helpers/CommonHelper";
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.LearningTeamView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.SearchWidgetUdfRefreshMixin],

    propTypes: {
        userContext: React.PropTypes.number,
        user: React.PropTypes.object,
        ctrCls: React.PropTypes.string,
        isNew: React.PropTypes.bool,
        teamId: React.PropTypes.number,
        creationMode : React.PropTypes.number
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            creationMode: Skilltron.model.TeamCreationTypes.TRAINER_OR_LEARNER 
        };
    },
    getInitialState: function () {
        return {
            teamTitle: "",
            teamDescription: "",
            teamImage: "",
            teamData: [],
            userListing: [],
            viewState: 1, // 1 - member listing, 2 - invite users, 3 - invite users through excel import
            editTeamImage: false,
            uploadImageStart: false,
            textForRecommendations: "",
            showLeavingConfirmation: false,
            tabViewState:1,
            searchText:"",
            previousSearchText:"",
            enrolledMembersCount:0,
            requestedMembers:[],
            selectedUsers: [],
            updateKey: new Date().valueOf(),
            optionsClicked: false,
            isMembersAddedAsync: false,
            teamImageId: null,
        };
    },

    componentDidMount: function () {
        if (this.props.isNew) {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
            });
        } else {
            this.getTeamDetails();
        }
    },

    componentDidUpdate: function(){
        var teamUserListingRef = this.refs.teamUserListing,
            userListingRef = this.refs.userListing;
        const {fetchingNewMembers,teamData,totalMemberCount} = this.state;
        if((teamUserListingRef?.clientHeight >= userListingRef?.clientHeight) &&
            !fetchingNewMembers && 
            (teamData.memberCollection.length < totalMemberCount)
            ){
            this.getMembersDetails();
        }
    },

    componentWillReceiveProps: function (nextProps) {
        if (!this.props.isNew && nextProps.isNew) {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                viewState: 2
            });
        }
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("learningTeams.team.gettingTeamProgress");
        return <div className={" view-team " + this.props.ctrCls}
                    key={0}>
            {this.renderBreadCrumb()}
            <div className="data-input-form teams-form-ctr  full-height">
                {this.getCenteredMessageDisplay("fetching-message " + this.props.ctrCls, message, true)}
            </div>
        </div>
    },

    onClosingBuzz : function() {
        var currentUrl = Skilltron.app.AppHelper.getCurrentHashPath();
        var previousUrl = Skilltron.app.AppHelper.getLastPrevHistoryURL();
        if(currentUrl == previousUrl){// Check if the current URL and the previous URL are same to handle back navigation
            window.history.go(-2); // If the condition is met, navigate back by two steps to avoid stay on the same page
        }
        else{
            window.history.back();
        }
     },

    showEmptyData: function () {
        const {teamTitle,teamDescription,teamImage,textForRecommendations} = this.state;
        const {ctrCls} = this.props;
        var canSave = (teamTitle !== "" && teamDescription !== "" && teamImage !== "");
        var centerAlign = "col-xs-12 col-sm-offset-1 col-sm-10 col-md-offset-2 col-md-8 col-lg-offset-3 col-lg-6";
        return (
            <div className={"create-teams-form app-form-container full-height " + ctrCls}>
                <SkilltronUI.util.BackNavigationControl ctrCls={"hierarchy-back-button back-btn"}/>
                <div className="data-input-form teams-form-ctr full-height full-width">
                    <div className={"{0} form-heading top-heading".format(centerAlign)}>
                        {S.getLocaleText("learningTeams.form.newTeamHeading")}
                    </div>
                    <div className="team-creation-form">
                        <Scrollbars>
                            <div className={centerAlign}>
                                <div className="input-item">
                                    <SkilltronUI.util.ExpandingTextArea rows="1" ctrCls="input-item team-name-input"
                                                                        onChange={this.onTeamNameChange}
                                                                        labelItem={S.getLocaleText("learningTeams.form.teamNameInputLabel")}
                                                                        placeholder={S.getLocaleText("learningTeams.form.teamNameInputLabelPlaceHolder")}
                                                                        isRequired={true}
                                                                        onBlur={this.getRecommendedImages}
                                                                        focused={true}
                                                                        maxCharacter={100}
                                    />
                                </div>

                                <div className="input-item">
                                    <SkilltronUI.util.ExpandingTextArea rows="1"
                                                                        ctrCls="input-item team-description-input"
                                                                        onChange={this.onTeamDescriptionChange}
                                                                        labelItem={S.getLocaleText("learningTeams.form.teamDescriptionInputLabel")}
                                                                        placeholder={S.getLocaleText("learningTeams.form.teamDescriptionInputLabelPlaceHolder")}
                                                                        isRequired={true}
                                                                        maxCharacter={500}
                                    />
                                </div>

                                <SkilltronUI.util.RequiredField ctrCls="input-item"
                                                                labelItem={S.getLocaleText("learningTeams.form.teamImageField")}>
                                    <SkilltronUI.util.ImageSelectorAndCropper
                                        label={S.getLocaleText("learningTeams.form.teamImageFieldMessage")}
                                        allowedAspectRatio={(4 / 3)} onReady={this.setTeamImage}
                                        includeRecommendations={true}
                                        defaultImages={Skilltron.model.CorpStockImages.Teams}
                                        textForRecommendations={textForRecommendations}
                                        autoCropArea={1} onSelectionCancelled={this.removeTeamImage}
                                        onImageError={this.removeTeamImage}/>
                                </SkilltronUI.util.RequiredField>
                            </div>
                        </Scrollbars>
                    </div>
                    <div className="button-container text-center">
                        <SkilltronUI.util.BackNavigationControl ref={"navBackButton"}
                                                                ctrCls={"secondary-button"}
                                                                displayLabel={"common.cancelButton"}
                                                                displayType={Skilltron.model.BackNavDisplayType.BUTTON}/>
                        <AppButton buttonLabel="common.createButton"
                                   buttonCls="action text-uppercase"
                                   buttonIconCls="icon-add"
                                   clickHandler={this.saveTeam} disabled={!canSave}/>
                    </div>
                </div>
            </div>
        );
    },

    showData: function () {
        let editTeamImageDiv = "", editTeamDesc = "", teamImageLabel = "", teamNameLabel = "", teamDescLabel = "";
        const { user,
                ctrCls
              } = this.props;
        const { teamData,
                enrolledMembersCount,
                editTeamImage,
                uploadImageStart,
                memberDetails
              } = this.state;
        const isDisabled = teamData.isDisabled;
        const isBuzzEnabled = user.isBuzzEnabled();
        const membersEnrolledCount = enrolledMembersCount;
        if (editTeamImage) {
            editTeamImageDiv = (
                <div className="input-item editable-expanding-textarea">
                    <SkilltronUI.util.ImageSelectorAndCropper
                        label={S.getLocaleText("learningTeams.form.teamImagePlaceHolder")}
                        defaultImageUrl={teamData.teamImageUrl}
                        value={teamData.teamImageUrl}
                        allowedAspectRatio={(4 / 3)} onReady={this.setTeamImage}
                        autoCropArea={1} onSelectionCancelled={this.removeTeamImage}
                        onImageError={this.removeTeamImage}/>
                    {
                        (uploadImageStart) ?
                            <div className="loading-spinner edit-image-button-container"/> :
                            <div className="edit-image-button-container">
                                <AppButton buttonCls="done-button-icon correction-icon" buttonIconCls="icon-correct"
                                           buttonData={Utils.emptyFn}
                                           clickHandler={this.updateTeam}/>
                                <AppButton buttonCls="close-button-icon deletion-icon" buttonIconCls="icon-close-delete"
                                           clickHandler={this.removeEditImage}/>
                            </div>

                    }
                </div>
            );
        } else {
            editTeamImageDiv = (
                <div className="input-item">
                    <SkilltronUI.util.SlickImage imageUrl={teamData.teamImageUrl} ctrCls="team-image"/>
                    {
                        ((memberDetails.memberRole===Skilltron.model.LearningTeam.TeamMemberRole.OWNER || teamData.isApplicableForContentAssignment())&& !isDisabled) &&
                        <AppButton buttonCls="edit-button" buttonIconCls="icon-edit"
                                   clickHandler={this.enableTeamImageEdit}/>
                    }
                </div>
            );
        }
        let actionButton = "";
        if ((memberDetails.memberRole===Skilltron.model.LearningTeam.TeamMemberRole.OWNER || teamData.isApplicableForContentAssignment())&& !isDisabled) {
            editTeamDesc = (
                <SkilltronUI.util.EditableExpandingTextAreaControl rows="1" ctrCls="input-item team-name-input"
                                                                   value={teamData.description}
                                                                   onChange={this.onTeamDescriptionChange}
                                                                   readonly={memberDetails.memberRole!==Skilltron.model.LearningTeam.TeamMemberRole.OWNER || isDisabled}
                                                                   placeholder={S.getLocaleText("learningTeams.form.teamDescriptionInputLabelPlaceHolder")}
                                                                   onEditComplete={this.updateTeamDescription}
                                                                   iconCls="icon-edit"
                                                                   showSpinnerPostEdit={true}
                                                                   mandatory={true}
                                                                   focused={true} maxCharacter={500}/>
            );

        } else {
            editTeamDesc = (
                <SkilltronUI.util.ExpandingTextArea ctrCls="input-item team-name-input"
                                                    value={teamData.description}
                                                    readonly={true}
                                                    focused={false}/>
            );

        }
        if (memberDetails.memberRole===Skilltron.model.LearningTeam.TeamMemberRole.OWNER && !teamData.isApplicableForContentAssignment()) {
            actionButton = (
                <div className="button-container text-center">
                    {(!isDisabled && isBuzzEnabled) &&
                    <AppButton buttonLabel={S.getLocaleText("learningTeams.form.postToBuzzBtnLabel")}
                               buttonCls="action text-uppercase"
                               buttonIconCls="icon-buzz"
                               disabled={false}
                               clickHandler={this.createBuzzToTeam}/>}
                </div>
            );
        } else if (memberDetails.memberStatus===Skilltron.model.LearningTeam.TeamMemberStatus.INVITED && !teamData.isApplicableForContentAssignment()) {
            var me = this;
            actionButton = (
                <div className="button-container text-center">
                    {!isDisabled && <AppButton buttonLabel={S.getLocaleText("learningTeams.form.acceptInviteBtnLabel")}
                                               buttonCls="action text-uppercase"
                                               buttonIconCls="icon-correct"
                                               clickHandler={function () {
                                                   me.updateMemberStatus(null, user.userId, Skilltron.model.LearningTeam.TeamMemberStatus.ENROLLED)
                                               }}/>}
                    {!isDisabled && <AppButton buttonLabel={S.getLocaleText("learningTeams.form.rejectInviteBtnLabel")}
                                               buttonCls="secondary-button text-uppercase"
                                               buttonIconCls="icon-close-delete"
                                               clickHandler={function () {
                                                   me.updateMemberStatus(null, user.userId, Skilltron.model.LearningTeam.TeamMemberStatus.REJECTED)
                                               }}/>}
                </div>
            );
        } else if (memberDetails.memberStatus===Skilltron.model.LearningTeam.TeamMemberStatus.ENROLLED) {
            actionButton = (
                <div className="button-container text-center">
                    {(!isDisabled && isBuzzEnabled && !teamData.isApplicableForContentAssignment()) && <AppButton buttonLabel={"learningTeams.form.postToBuzzBtnLabel"}
                                                                  buttonCls="action text-uppercase"
                                                                  buttonIconCls="icon-buzz"
                                                                  clickHandler={this.createBuzzToTeam}/>}

                    {(!isDisabled && (memberDetails.memberRole === Skilltron.model.LearningTeam.TeamMemberRole.MEMBER) && !teamData.isApplicableForContentAssignment())
                        && <AppButton buttonLabel={"learningTeams.form.leaveThisTeamBtnLabel"}
                                      buttonCls="action text-uppercase negative-button"
                                      buttonIconCls="icon-reupload"
                                      clickHandler={this.showLeavingConfirmation}/>
                    }
                </div>
            );
        } else {
            if (memberDetails.memberStatus===Skilltron.model.LearningTeam.TeamMemberStatus.REQUESTED && !teamData.isApplicableForContentAssignment()) {
                actionButton = (
                    <div className="button-container text-center">
                        <div className={"request-status-message"}>
                            {S.getLocaleText("learningTeams.form.waitingForApprovalMessage")}
                        </div>
                    </div>
                )
            } else if (memberDetails.memberStatus===Skilltron.model.LearningTeam.TeamMemberStatus.REJECTED && !teamData.isApplicableForContentAssignment()) {
                actionButton = (
                    <div className="button-container text-center">
                        {!isDisabled &&
                        <AppButton buttonLabel={S.getLocaleText("learningTeams.form.requestToJoinAgainBtnLabel")}
                                   buttonCls="action text-uppercase"
                                   buttonIconCls="icon-correct"
                                   buttonData={true}
                                   clickHandler={this.requestOwnerToJoin}/>}
                    </div>
                );
            } else {
                actionButton = (
                    <div className="button-container text-center">
                        {(!isDisabled && !teamData.isApplicableForContentAssignment() ) &&
                        <AppButton buttonLabel={S.getLocaleText("learningTeams.form.requestToJoinBtnLabel")}
                                   buttonCls="action text-uppercase"
                                   buttonIconCls="icon-correct"
                                   buttonData={false}
                                   clickHandler={this.requestOwnerToJoin}/>}
                    </div>
                );
            }

        }
        if (memberDetails.memberRole===Skilltron.model.LearningTeam.TeamMemberRole.OWNER) {
            teamImageLabel = (
                <div className="input-label-item">
                    {S.getLocaleText("learningTeams.form.teamImageField")}
                </div>
            );
            teamNameLabel = (
                <div className="input-label-item">
                    {S.getLocaleText("learningTeams.form.teamNameInputLabel")}
                </div>
            );
            teamDescLabel = (
                <div className="input-label-item">
                    {S.getLocaleText("learningTeams.form.teamDescriptionInputLabel")}
                </div>
            );
        }
        return (
            <div className={" view-team " + ctrCls}>
                {this.renderBreadCrumb(memberDetails.memberRole===Skilltron.model.LearningTeam.TeamMemberRole.OWNER||teamData.isApplicableForContentAssignment(),isDisabled)}
                <div className="data-input-form teams-form-ctr col-md-4 col-ld-3 full-height">
                    <Scrollbars>
                        <div className="team-card-container">
                            {editTeamImageDiv}
                            <div className="input-item team-members-count">{membersEnrolledCount}<span className="member-text">{membersEnrolledCount === 1 ? S.getLocaleText("learningTeams.listing.members.singular") : S.getLocaleText("learningTeams.listing.members.plural") }</span></div>
                            <div className="team-description">{editTeamDesc}</div>
                            <div className="team-buttons">{actionButton}</div>
                        </div>
                    </Scrollbars>
                </div>
                {this.renderRightPane()}
                {this.renderLeavingConfirmation()}
            </div>
        );
    },

    onTeamScroll:function(){ 
        if(!this.state.fetchingNewMembers && this.state.teamData.memberCollection.length<this.state.totalMemberCount){
            this.getMembersDetails();
        }
    },

    onRequestScroll:function(){
        if(!this.state.fetchingNewRequest && this.state.requestedMembers.length<this.state.totalRequestCount){
            this.getRequestedMembers();
        }
    },

    getRequestedMembers:function(){
        var me=this;
        me.setState({
            fetchingNewRequest:true
        });
        var queryParams={
            limit:20,
            offset:this.state.requestedMembers.length,
            memberStatus:Skilltron.model.LearningTeam.TeamMemberStatus.REQUESTED
        };
        var apiToCall="api/teams/{0}/members?{1}".format(this.props.teamId,Skilltron.app.AppHelper.getJoinQueryString(queryParams));
        var getTeamsDetailsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(apiToCall),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var data=JSON.parse(responseText);
                var requestedMembers=me.state.requestedMembers;
                if(requestedMembers.length===0){
                    requestedMembers=data.teamMembers;
                }
                else{      
                    data.teamMembers.forEach(function (teamItem,i) {
                        requestedMembers.push(teamItem);
                    });
                }
                me.setState({
                    requestedMembers:requestedMembers,
                    totalRequestCount:data.teamMemberCount,
                    fetchingNewRequest:false
                });
                
            }
        });
        getTeamsDetailsOperation.submitRequest();
    },

    getTeamDetails:function(){
        var me = this;
        var getTeamsDetailsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/teams/{0}/".format(this.props.teamId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var data= JSON.parse(responseText);
                var memberDetails=[];
                var teamData = new Skilltron.model.LearningTeam(data);   
                if(data.memberDetails.length>0){
                    memberDetails=data.memberDetails[0];
                }   
                me.setState({
                    teamData: teamData,
                    memberDetails: memberDetails,
                    enrolledMembersCount:data.enrolledTeamMemberCount
                },function(){
                   me.getMembersDetails(); 
                });
            }
        });
        getTeamsDetailsOperation.submitRequest({
            scope: this,
            errorHandler: (status, statusText, responseText) => {
                const response = JSON.parse(responseText || "{}");
                if (response?.errorCode === "ACCESS_DENIED_MANAGE_TEAMS") {
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("common.accessDeniedErrorMessage")                        
                    });
                    me.onClosingBuzz()
                }
            }
        });
    },

    getMembersDetails:function(){
        var me=this;
        me.setState({
            fetchingNewMembers:true
        });
        var queryParams={
            searchText:this.state.searchText,
            limit:20,
            offset:this.state.teamData.memberCollection.length
        };
        if(this.state.memberDetails.memberRole===Skilltron.model.LearningTeam.TeamMemberRole.MEMBER){
            queryParams.memberStatus=Skilltron.model.LearningTeam.TeamMemberStatus.ENROLLED;
        }
        var apiToCall="api/teams/{0}/members?{1}".format(this.props.teamId,Skilltron.app.AppHelper.getJoinQueryString(queryParams));
        var getTeamsDetailsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(apiToCall),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var data=JSON.parse(responseText);
                var teamData=me.state.teamData;
                if(teamData.memberCollection.length===0){
                    teamData.memberCollection=data.teamMembers;
                }
                else{      
                    data.teamMembers.forEach(function (teamItem,i) {
                        teamData.memberCollection.push(teamItem);
                    });
                }
                const mapTeamMembers = new Map(teamData?.memberCollection?.map(o => [o.userId, o]));
                teamData.memberCollection = [...mapTeamMembers?.values()];
                me.setState({
                    teamData: teamData,
                    fetchingNewMembers:false,
                    totalMemberCount:data.teamMemberCount,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    updateKey: new Date().valueOf()
                });
                
            }
        });
        getTeamsDetailsOperation.submitRequest({
            scope: this,
            errorHandler: (status, statusText, responseText) => {
                const response = JSON.parse(responseText || "{}");
                if (response?.errorCode === "ACCESS_DENIED_MANAGE_TEAMS") {
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("common.accessDeniedErrorMessage")                        
                    });
                    me.onClosingBuzz()
                }
            }
        });
    },

    onSearch:function(){
        const {searchText,previousSearchText} = this.state;
        if(previousSearchText.trim() !== searchText.trim()){
            this.setState({
                previousSearchText: searchText,
                updateKey: new Date().valueOf()
            })
        }
    },

    getAllUsersOperation: function () {
        if (this.state.userListing.length === 0) {
            this.refs.userListing.showLoadingSpinner();
            var me = this;
            var getAllUsers = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getAllUsers"),
                parameterString: JSON.stringify([]),
                callback: function (responseText) {
                    var userList = JSON.parse(responseText);
                    me.setState({userListing: userList});
                }
            });
            getAllUsers.submitRequest();
        }
    },

    updateTeamDescription: function (desc, callBack) {
        this.state.teamData.description = desc;
        this.setState({teamData: this.state.teamData}, function () {
            this.updateTeam(null, callBack);
        });
    },

    updateTeamTitle: function (title, callBack) {
        this.state.teamData.name = title;
        this.setState({teamData: this.state.teamData}, function () {
            this.updateTeam(null, callBack);
        });
    },

    enableTeamImageEdit: function () {
        this.setState({editTeamImage: true});
    },

    removeEditImage: function () {
        this.setState({editTeamImage: false});
    },

    renderRightPane: function () {
        var toRender,toRenderInfo="";
        var isDisabled = (this.state.teamData.isDisabled);
        var isUserEnrolled = this.state.teamData.isUserEnrolled(this.props.user.userId);
        var tabs = [{
            name: this.state.teamData.isApplicableForContentAssignment() ? S.getLocaleText("learningTeams.listing.members.plural") : S.getLocaleText("ListingViewSkillDetails.tabs.infoTabText"),
            data: 1,
            ctrCls: "team-info-tab",
            active: this.state.tabViewState === 1
        }];
        if(!this.state.teamData.isApplicableForContentAssignment())
        {
            tabs.push({
                name: S.getLocaleText("ListingViewSkillDetails.tabs.requestReceivedText"),
                data: 2,
                ctrCls: "team-request-tab",
                active: this.state.tabViewState === 2
            });
        }
        if (this.props.user.isBuzzEnabled() && !this.state.teamData.isApplicableForContentAssignment()) {
            tabs.push({
                name: S.getLocaleText("common.buzz"),
                data: 3,
                ctrCls: "team-buzz-tab",
                active: this.state.tabViewState === 3,
            });
        }
        if (this.state.viewState === 1){
            toRenderInfo = this.renderTeamUserListingWidget();
        }
        else if(this.state.viewState === 2) {
            let me = this;
            let extraQueryParams = {
                    excludeTeamMembers: true,
                    teamId: this.state?.teamData?.teamId,
                    restrictToMyUsers: this.props.user.isRestrictedAdminUser(),
                    userContexts: [Skilltron.app.AppHelper.UserContexts.LEARNER,Skilltron.app.AppHelper.UserContexts.SKILLMASTER]
                };
            toRenderInfo = (
                <div className="col-xs-12 no-padding full-height team-user-listing">
                    <SkilltronUI.util.UserSelectionWidget key={"teamselection"}
                                                          user={this.props.user}
                                                          onProcessSelection={this.saveUsersToTeam}
                                                          proceedButtonLabel={ (count)=> {
                                                              return this.getProceedButtonLabel(count)
                                                          }}
                                                          extraQueryParams={extraQueryParams}
                                                          onCancel={this.removeInviteScreen}/>
                </div>
            );
        }
        else if(this.state.viewState === 3) {
            toRenderInfo = this.renderImportMembersView()
              
        }
        switch (this.state.tabViewState) {
            case this.tabViewState.INFOVIEW:
                toRender = toRenderInfo;
                break;
            case this.tabViewState.REQUESTVIEW:
                toRender=this.renderRequestedUsers();
                break;
            case this.tabViewState.BUZZVIEW:
                toRender =<div className="team-listing-wrapper buzz-view">
                                <Scrollbars className="skill-list team-list "> 
                                    <SkilltronUI.view.corporate.buzz.MyBuzzPostsListingView user={this.props.user}
                                                                            isFullScreen={true}
                                                                            shareType={Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_TEAM}
                                                                            contextId={this.props.teamId}
                                                                            isCommonEntityFilterRequired={false}
                                                                            canAddTeamBuzz={!isDisabled}
                                                                            isUserEnrolledToTeam={isUserEnrolled}
                                                                            userContext={this.props.userContext}
                                                                            createBuzzToTeam={this.createBuzzToTeam}/>
                                </Scrollbars>
                            </div>;
                break;
        }
        var tabView =
        (<TabbedComponent tabs={tabs} ctrCls={"new-tabs-container hidden-xs"} iconCls={"icon-mmodule-count"}
                                   onTabSelection={this.changeViewState}/>);
        return (
            <div className="col-md-8 col-ld-9 team-listing-ctr">
                {tabView}
                {toRender}
            </div>
        );
    },

    getProceedButtonLabel: function (count) {
        const {teamData} = this.state;

        return  teamData.isApplicableForContentAssignment() 
                ? 
                (count === 1 
                    ?
                    S.getLocaleText("learningTeams.form.addBtnLabelWithCount.singular").format(count) 
                    :
                    S.getLocaleText("learningTeams.form.addBtnLabelWithCount.plural").format(count)
                    
                ) 
                : 
                S.getLocaleText("learningTeams.form.proceedBtnLabel").format(count);
    },

    changeViewState:function(tabIndex,viewState){
        this.setState({
            tabViewState:viewState
        },function(){
            if(this.state.tabViewState===2){
                this.getRequestedMembers();
            }
        });
    },  

    setSearchText:function(e){
        this.setState({
            searchText:e.target.value
        },()=>{
            if(this.state.searchText === "")
                this.getMembersDetails()
        });
    },

    renderRequestedUsers: function () {
        var isDisabled = (this.state.teamData.isDisabled);
        if(this.state.fetchingNewRequest && this.state.requestedMembers.length === 0){
            return(
                <SkilltronUI.util.EmptyDataView ctrCls={""} iconCls={""}
                    displayMsg="Fetching Requested Members"/>
            );
        }
        if (this.state.memberDetails.memberRole!==Skilltron.model.LearningTeam.TeamMemberRole.OWNER|| this.state.requestedMembers.length === 0) {
            return(
                <SkilltronUI.util.EmptyDataView
                    ctrCls="empty-teams single-view"
                    displayMsg={S.getLocaleText("learningTeams.listing.noRequestReceivedLabel")}
                    imageUrl="Images/buzz/no-user-request-found.svg"/>
            );
        }
        var me = this;
        var toRender = this.state.requestedMembers.map(function (user) {
            return (
                <div key={"useritem-{0}".format(user.userId)}
                     className="user-listing-item user-thumbnail-list user-with-action ">
                    <SkilltronUI.util.UserListItem
                        userItem={user}
                        ctrCls="requested-members"
                    />
                    {!isDisabled && <AppButton buttonCls="done-button-icon correction-icon" buttonIconCls="icon-correct"
                                               clickHandler={function () {
                                                   me.updateMemberStatus(null, parseInt(user.userId), Skilltron.model.LearningTeam.TeamMemberStatus.ENROLLED)
                                               }}/>}
                    {!isDisabled &&
                    <AppButton buttonCls="close-button-icon deletion-icon" buttonIconCls="icon-close-delete"
                               clickHandler={function () {
                                   me.updateMemberStatus(null, parseInt(user.userId), Skilltron.model.LearningTeam.TeamMemberStatus.REJECTED)
                               }}/>}
                </div>
            );
        });
        return (
            <div className="requested-member-container" onScroll={this.onRequestScroll}>
                <Scrollbars>
                    <div className="invitation-header">{S.getLocaleText("learningTeams.listing.invitationRequestLabel")}</div>
                    <div className="user-listing teams-user-list">
                        {toRender}
                    </div>
                </Scrollbars>
            </div>
        );

    },

    saveUsersToTeam: function (memberList) {
        const {teamData} = this.state;
        var me = this;
        var membersToAdd = memberList.map(function (memberItem) {
            return {
                teamId: teamData.teamId,
                memberId: memberItem.userId,
                memberStatus: teamData.isApplicableForContentAssignment() ? Skilltron.model.LearningTeam.TeamMemberStatus.ENROLLED : Skilltron.model.LearningTeam.TeamMemberStatus.INVITED,
                memberRole: Skilltron.model.LearningTeam.TeamMemberRole.MEMBER
            };
        }, this);
        Skilltron.app.AppHelper.showLoadingMask({
            text: teamData.isApplicableForContentAssignment() ? S.getLocaleText("learningTeams.listing.enrollingInProgress") : S.getLocaleText("learningTeams.listing.invitingInProgress")
        });
        var addTeamMemberOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/team/addTeamMembersAsynch"),
            parameterString: JSON.stringify(membersToAdd),
            callback: function (responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();
                
                me.setState({
                    viewState: 1,
                    isMembersAddedAsync: true, 
                    updateKey: new Date().valueOf()
                },()=>{
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("learningTeams.addUsersInBackgroundMsg")
                    })
                });
            }
        });
        addTeamMemberOperation.submitRequest({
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

    },

    renderLeavingConfirmation: function () {
        if (this.state.showLeavingConfirmation) {
            return <SkilltronUI.util.LocalizedOverlay ctrCls="journey-planner-overlay learner-message-overlay">
                <SkilltronUI.util.CorporateUserConfirmationAlert
                    ctrCls={"leave-team-alert"}
                    messageText={S.getLocaleText("learningTeams.team.leaveTeamAlert")}
                    onSubmit={this.optOutTeamMember}
                    onCancel={this.hideLeavingConfirmation}
                />
            </SkilltronUI.util.LocalizedOverlay>;
        } else {
            return "";
        }

    },

    showLeavingConfirmation: function () {
        this.setState({
            showLeavingConfirmation: true
        });
    },

    hideLeavingConfirmation: function () {
        this.setState({
            showLeavingConfirmation: false
        });
    },

    optOutTeamMember: function () {
        var userToRemove = {userId: this.props.user.userId};
        var updateMemberDetails=this.state.memberDetails;
        updateMemberDetails.memberStatus = Skilltron.model.LearningTeam.TeamMemberStatus.UNENROLLED;
        this.onUserRemove(userToRemove, function (me) {
            me.setState({
                showLeavingConfirmation: false,
                memberDetails:updateMemberDetails,
                updateKey: new Date().valueOf()
            }, function () {
                me.onCancel();
            });
        });
    },

    onUserRemove: function (userItem, callback) {
        callback = callback || Utils.emptyFn;
        var toRemoveTeamId = parseInt(userItem.userId);
        var me = this;
        var deletMemberFromTeamOperationUser = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/team/removeTeamMember/{0}/{1}".format(this.state.teamData.teamId, toRemoveTeamId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                me.state.teamData.removeTeamMember(toRemoveTeamId);
                if (userItem.memberStatus === Skilltron.model.LearningTeam.TeamMemberStatus.ENROLLED){
                    me.updateEnrolledMembersCount(me.state.enrolledMembersCount -1)
                }
                me.setState({
                    searchText: "",
                    isMembersAddedAsync: false
                }, function () {
                    callback(me);
                });
            }
        });
        deletMemberFromTeamOperationUser.submitRequest({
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
    },

    removeTeamMembers: function () {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("learningTeams.team.deleteUsersInProgress")
        });
        const { selectedUsers,teamData } = this.state;
        let queryParams = {
            teamId: teamData.teamId,
            teamMemberIds: selectedUsers
        };
        const enrolledSelectedUserCount= [...selectedUsers?.filter((userId) => teamData.isUserEnrolled(userId) && !teamData.isTeamOwner(userId)) ].length
        const apiToCall = "api/team/removeTeamMembers";
        const removeTeamMembers = new Promise((resolve, reject) => {
            new Heuristix.AjaxCaller({
                serviceUrl:Skilltron.app.AppHelper.getServerUrl(apiToCall),
                callType: Heuristix.AjaxCaller.MethodTypes.DELETE,
                parameterString: JSON.stringify(queryParams),
                headers: [{ name: "Content-type", value: "application/json" }],
                callback: data => {
                    const response = JSON.parse(data);
                    resolve(response);
                }
            }).submitRequest({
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
        removeTeamMembers.then((response)=>{
            this.updateEnrolledMembersCount(this.state.enrolledMembersCount - enrolledSelectedUserCount)
            this.setState({
                searchText: "",
                updateKey: new Date().valueOf(),
                isMembersAddedAsync: false,
                optionsClicked: false
            },()=>Skilltron.app.AppHelper.hideLoadingMask())
        })
          
    },

    setTeamImage: function (url, imageId = null) {
        this.setState({teamImage: url, teamImageId: imageId});
    },

    removeTeamImage: function () {
        this.setState({teamImage: ""});
    },

    onTeamNameChange: function (title) {
        const trimmedInput = trimText(title);
        this.setState({teamTitle: trimmedInput});
    },

    onTeamDescriptionChange: function (desc) {
        const trimmedInput = trimText(desc);
        this.setState({teamDescription: trimmedInput});
    },

    createTeamMetaData: function() {
        const {creationMode} = this.props;
        const teamMeta = { 
                            invitationFlow: creationMode === Skilltron.model.TeamCreationTypes.ADMIN ? false : true,
                            applicableForSocial: creationMode === Skilltron.model.TeamCreationTypes.ADMIN ? false : true,
                            applicableForContentAssignment: creationMode === Skilltron.model.TeamCreationTypes.ADMIN ? true : false
                         };
        return JSON.stringify(teamMeta)
    },

    saveTeam: function () {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("learningTeams.team.createTeamProgress").format(this.state.teamTitle)
        });
        var teamToCreate = {
            teamName: this.state.teamTitle,
            teamDescription: this.state.teamDescription,
            teamImageUrl: this.state.teamImage,
            teamType: 1,
            teamMetaData : this.createTeamMetaData()
        };
        var me = this;
        var createTeamOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/team/addTeam"),
            parameterString: JSON.stringify(teamToCreate),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var teamId = JSON.parse(data);
                me.onCancel();
            }
        });
        createTeamOperation.submitRequest({
            scope: this,
            errorHandler: (status, statusText, responseText) => {
                const response = JSON.parse(responseText || "{}");
                if (response?.errorCode === "ACCESS_DENIED_MANAGE_TEAMS") {
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("common.accessDeniedErrorMessage")
                    });
                }
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        this.state.teamImageId !== null && Skilltron.app.ImageServiceHelper.updateUnsplashImageTracker(this.state.teamImageId);
    },

    updateTeam: function (e, callBack) {
        var teamToCreate = {
            teamId: this.state.teamData.teamId,
            teamName: this.state.teamData.name,
            teamDescription: this.state.teamData.description,
            teamImageUrl: this.state.teamImage,
        };
        var me = this;

        var updateTeamOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/team/updateTeam"),
            parameterString: JSON.stringify(teamToCreate),
            callback: function (data) {
                var teamImageUrl = JSON.parse(data);
                if (teamImageUrl !== "") {
                    me.state.teamData.teamImageUrl = teamImageUrl;
                    me.setState({uploadImageStart: false, editTeamImage: false})
                }
                callBack();
            }
        });
        if (this.state.editTeamImage) {
            this.setState({uploadImageStart: true}, function () {
                updateTeamOperation.submitRequest();
            });
            this.state.teamImageId !== null && Skilltron.app.ImageServiceHelper.updateUnsplashImageTracker(this.state.teamImageId);
        } else {
            updateTeamOperation.submitRequest();
        }
    },

    onCancel: function () {
        this.refs.navBackButton.goBack();
    },

    renderInviteButton: function () {
        const {teamData,memberDetails,searchText,isDataLoading,isMembersAddedAsync} = this.state;
        const canRenderInviteButtons = (teamData?.memberCollection?.length || searchText !=="" || isDataLoading || isMembersAddedAsync);
        if(canRenderInviteButtons) {
            let isDisabled = (teamData?.isDisabled);
            let importMembersBtn = null ,inviteMoreMembersBtn = null, refreshBtn =  null,collapsibleBtn = null;
            let canAddUser = (memberDetails.memberRole===Skilltron.model.LearningTeam.TeamMemberRole.OWNER || teamData.isApplicableForContentAssignment()) && !isDisabled;
            let renderSearchbar =   <div className="members-search-bar">
                                        <input 
                                            type="text" 
                                            value={searchText} 
                                            onChange={this.setSearchText} 
                                            onKeyDown ={this.handleSearchKeyDown}
                                            placeholder={S.getLocaleText("learningTeams.form.userSearchLabel")}/>

                                        {searchText!==""&&
                                            <div className="clear-search" onClick={this.clearSelectedMembers}>
                                                <AppIcon iconCls="corp-close-icon" ctrCls="close-icon" isNewIcon={true} />
                                            </div>
                                        }
                                        <div className="search-members" onClick={this.onSearch}>
                                            <AppIcon iconCls="icon-search" iconCtrCls="member-search"/>
                                        </div>
                                    </div>;
            if(canAddUser){
                importMembersBtn = <SkilltronUI.util.UserImportButton ctrCls={"secondary-button"}
                                        ref={"team-excel-import"}
                                        buttonLabel={S.getLocaleText("learningTeams.form.importBtnLabel")}
                                        clickHandler={this.promptForImportMembersFileSelection}
                                        isCustomImport={true}
                                        onTemplateImport= {this.exportUserImportTemplateToExcel}
                                        toolTipLabel={S.getLocaleText("learningTeams.form.downloadImportTemplate")}/>;
                inviteMoreMembersBtn = <AppButton buttonLabel={teamData.isApplicableForContentAssignment() ? S.getLocaleText("learningTeams.form.addBtnLabel") : S.getLocaleText("learningTeams.form.inviteBtnLabel")}
                                            buttonCls=" text-uppercase"
                                            buttonIconCls="icon-emailsettings"
                                            clickHandler={this.inviteMoreMembers}/>;

                refreshBtn =<div className={"reload-btn {0}".format(isDataLoading ? "disabled" : "")} onClick={!isDataLoading && this.reloadMembersData}>
                                <AppIcon
                                isNewIcon={true}
                                iconCls="corp-refresh-icon"/>
                            </div>;

                collapsibleBtn = this.renderCollapsibleButtons();
                
            }
            
            return (
                <div className="team-user-invite-ctr">
                    {renderSearchbar}
                    {importMembersBtn} 
                    {inviteMoreMembersBtn}
                    {refreshBtn}
                    {collapsibleBtn}
                </div>
            );
        }
        return '';
    },

    renderCollapsibleButtons: function(){
        const {selectedUsers,optionsClicked} = this.state;
        const deleteCtrCls = selectedUsers?.length > 0 ? " " : "read-only";
        const expandedOptions=(
            <div className="options-container">
                <li key="1" className={"option-item list-group-item {0}".format(deleteCtrCls)} onClick={this.removeTeamMembers}>{S.getLocaleText("common.delete")}</li>
            </div>);

        return(
            <div className={"button-container"}>
                <div className="options-button-container team-expandable-button-container"
                    onBlur={this.collapseOptions}
                    tabIndex={0}>
                    <div className="dots-icon" onClick={this.expandOptions}>
                        <AppIcon ctrCls="three-dots-icon corp-three-dots-icon" iconCls="icon-more" tabIndex={0}/>
                    </div>
                    {optionsClicked && <div className="setting-overlay" onClick={this.collapseOptions}></div>}
                    {optionsClicked && expandedOptions}
                </div>
            </div>
        )
    },

    expandOptions: function (e) {
        e.stopPropagation();
        this.setState({
            optionsClicked: !this.state.optionsClicked
        });
    },

    collapseOptions: function (e) {
        e.stopPropagation();
        this.setState({
            optionsClicked:false
        });
    },

    clearSelectedMembers:function(){
        this.setState({
            searchText:"",
            previousSearchText:"",
            updateKey: new Date().valueOf()   
        })
    },

    reloadMembersData:function(){
        var teamData=this.state.teamData;
        teamData.memberCollection=[];
        this.setState({
            searchText:"",
            teamData:teamData   
        },function(){
            this.reloadData();
        })
    },

    reloadData: function () {
        var me = this;
        var queryParams={
            searchText:this.state.searchText,
            limit:20,
            offset:this.state.teamData.memberCollection.length
        };
        var apiToCall="api/teams/{0}/members?{1}".format(this.props.teamId,Skilltron.app.AppHelper.getJoinQueryString(queryParams));
        this.setState({isDataLoading: true});
        var getTeamsDetailsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(apiToCall),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var data=JSON.parse(responseText);
                var teamData=me.state.teamData;
                if(teamData.memberCollection.length===0){
                    teamData.memberCollection=data.teamMembers;
                }
                else{      
                    data.teamMembers.forEach(function (teamItem,i) {
                        teamData.memberCollection.push(teamItem);
                    });
                }
                const mapTeamMembers = new Map(teamData?.memberCollection?.map(o => [o.userId, o]));
                teamData.memberCollection = [...mapTeamMembers?.values()];
                me.setState({
                    isDataLoading: false,
                    teamData: teamData,
                    selectedUsers: [],
                    updateKey: new Date().valueOf()
                });
                
            }
        });
        getTeamsDetailsOperation.submitRequest();
        
    },


    handleSearchKeyDown: function (e) {
        if (e.keyCode === 13) { //enter
            this.onSearch();
        }
    },

    inviteMoreMembers: function () {
        this.setState({viewState: 2});
    },

    renderImportMembersView: function () {
        const {teamData ,membersToImport,uploadedUsersCount} = this.state;
        var columns = Skilltron.model.User.getUserSearchWidgetConfig();
        columns.forEach(function(column){
            column.cls += " half-string-column";
        });
        var headerText = "";
        if(membersToImport.length === 0 && uploadedUsersCount === 1) {
            headerText = teamData.isApplicableForContentAssignment() ? S.getLocaleText("learningTeams.addNoUserLabel") : S.getLocaleText("learningTeams.inviteNoUserLabel");
        }
        else if(membersToImport.length === 1 && uploadedUsersCount === 1) {
            headerText = teamData.isApplicableForContentAssignment() ? S.getLocaleText("learningTeams.addUserLabel") : S.getLocaleText("learningTeams.inviteUserLabel");
        }
        else if(membersToImport.length === 0 && uploadedUsersCount > 1) {
            headerText = teamData.isApplicableForContentAssignment() ? S.getLocaleText("learningTeams.addNoUsersLabel").format(uploadedUsersCount) : S.getLocaleText("learningTeams.inviteNoUsersLabel").format(uploadedUsersCount);
        }
        else if(membersToImport.length === uploadedUsersCount) {
            headerText =teamData.isApplicableForContentAssignment() ? S.getLocaleText("learningTeams.addAllUsersLabel").format(uploadedUsersCount) :  S.getLocaleText("learningTeams.inviteAllUsersLabel").format(uploadedUsersCount);
        }
        else {
            headerText = teamData.isApplicableForContentAssignment() ? S.getLocaleText("learningTeams.addUsersLabel").format(membersToImport.length,uploadedUsersCount) : S.getLocaleText("learningTeams.inviteUsersLabel").format(membersToImport.length,uploadedUsersCount);
        }

        return <div className={"user-import-selection import-users"}>
                <div className ="header-ctr">
                    <div className={"header"}> {headerText} </div>
                    {(membersToImport.length < uploadedUsersCount) &&
                        <Toast
                            toastId={new Date().valueOf()}
                            message={S.getLocaleText("learningTeams.importUsersExceptionMsg")}
                            autoDismiss={false}
                            type={Toast.Type.WARNING}
                            position={Toast.Position.TOP_RIGHT}
                            showTitle={false}
                            onClose={this.hideToast}
                            />
                    }        
                </div>
                <SkilltronUI.util.SearchWidget
                    ctrCls={"col-xs-12 half-string-column"}
                    rowsData={membersToImport.slice(0,25)}
                    defaultSelectedList={membersToImport}
                    onRecordSetRendered={this.fetchAndUpdateUDFValuesForUsers}
                    identifierColumn="index"
                    nonSelectable={true}
                    searchable={false}
                    proceedButtonLabel={S.getLocaleText("common.import")}
                    onProcessSelection={this.onImportUserSelection}
                    onCancel={this.hideImportUsersSelection}
                    columns={columns}/>
            </div>
    },

    onImportUserSelection: function (memberData) {
        var data = this.state.membersToImport;
       this.setState({
           viewState: 1
       },this.saveUsersToTeam.bind(null,data));
    },

    hideImportUsersSelection: function () {
        this.setState({
                viewState: 1,
                membersToImport: []
        });
    },

    promptForImportMembersFileSelection: function () {
        var allowedFileTypes = ["xls", "xlsx"];
        this.localFileSelectorToImport = new Skilltron.ui.file.LocalFileSelector({
            allowedFileTypes: allowedFileTypes,
            onFileSelectChange: this.onLocalFileSelectedToImportMembers,
            onFileSelectionFailed: this.props.onFileSelectionFailed,
            isForExcelNameValidation: true
        });
        this.localFileSelectorToImport.openFileBrowser();
    },

    onLocalFileSelectedToImportMembers: function () {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("common.processingExcel")});
        var url = "api/team/importUserForTeam?teamId={0}".format(this.state.teamData.teamId);

        var parseUserListOperation = new Heuristix.AjaxFileUploader({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(url),
            fileObj: this.localFileSelectorToImport.getFile(),
            callback: function (parseResponse) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = (parseResponse.target) ? parseResponse.target.responseText : parseResponse;
                var parsedResult = JSON.parse(result); 
                if (parsedResult !== "[]" && parsedResult.message !== "[]") { 
                    var resultUsers = JSON.parse(parsedResult), membersToImport = [];
                    resultUsers.invitableUsers.forEach(function (userData,index) {
                        if( userData.userStatus === Skilltron.model.LearningTeam.TeamMemberStatus.UNENROLLED ||
                            userData.userStatus === 6 ) {  // new user invite
                                userData.index=index;
                                membersToImport.push(userData);
                            }
                    });
                    me.setState({
                        membersToImport: membersToImport,
                        uploadedUsersCount: resultUsers.uploadedUsersCount,
                        viewState: 3
                    });
                } else {
                    me.setState({
                        viewState: 1
                    },
                    function () {
                        Skilltron.app.AppHelper.showUserAlert({messageText:
                            S.getLocaleText("learningTeams.emptyDataMsg")})
                    });
                }
            }
        });
        parseUserListOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                var response = JSON.parse(responseText);
                if (response?.errorCode === "ACCESS_DENIED_MANAGE_TEAMS") {
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("common.accessDeniedErrorMessage")                        
                    });
                }
                else{
                var errorMessage = Skilltron.app.ConnectivityHelper.getFileUploadErrorMessage(response);
                Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
                }
            }
        });

    },

    exportUserImportTemplateToExcel: function () {

        var excelColumns =  [
                                {
                                    fieldName: 'userName',
                                    fieldDisplayName: S.getLocaleText("common.userName",null,null, "en")
                                },
                                {
                                    fieldName: 'userEmail',
                                    fieldDisplayName: S.getLocaleText("common.userEmail", null, null, "en")
                                }
                            ];

        var excelRows = [{
            userName: "",
            userEmail: ""
        }];
        var exportRequest = {
            excelFields: excelColumns,
            data: excelRows,
            workSheetName: S.getLocaleText("learningTeams.export.workSheetName") 
        };

        var me = this;
        var exportRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/exportDataToExcel"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(exportRequest),
            callback: function (data) {
                var fileData = [data];
                var fileName = S.getLocaleText("learningTeams.export.workSheetNameWithExtension") ;
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
            }
        });
        exportRequest.submitRequest({responseType: "arraybuffer"});
    },

    createBuzzToTeam: function (data) {
        var buzzPostParams = {
            buzzPostShareType: Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_TEAM,
            buzzPostContextId: this.props.teamId,
            buzzPostContextType: Skilltron.model.BuzzPostItem.BuzzPostContextTypes.TEAM,
            buzzPostContent: "",
            buzzPostType: 1,
            buzzPostMetaData: ""
        };
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("learningTeams.form.creatingNewBuzzLabel").format(S.getLocaleText("common.buzz"))});
        var generateBuzzPost = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/buzz/createBuzzPost"),
            parameterString: JSON.stringify(buzzPostParams),
            callback: function (responseData) {
                Skilltron.app.AppHelper.hideLoadingMask();
                responseData = JSON.parse(responseData);
                sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, Skilltron.app.AppHelper.getCurrentHashPath());
                Skilltron.app.AppHelper.navigateToUrl("/teams/{0}/buzz/{1}"
                    .format(me.props.teamId, responseData.buzzPostId));
            }
        });
        generateBuzzPost.submitRequest();
    },

    removeInviteScreen: function () {
        this.setState({viewState: 1});
    },

    updateMemberStatus: function (e, toUpdateMemberId, memberStatus) {
        this.state.teamData.setCurrentUserStatus(memberStatus, toUpdateMemberId);
        var updateMemberDetails=this.state.memberDetails;
        updateMemberDetails.memberStatus=memberStatus;
        var memberToUpdate = {
            teamId: this.state.teamData.teamId,
            memberId: toUpdateMemberId,
            memberStatus: memberStatus,
        };
        var me = this;
        var updateTeamOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/team/updateTeamMemberStatus"),
            parameterString: JSON.stringify(memberToUpdate),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                // if (memberStatus === Skilltron.model.LearningTeam.TeamMemberStatus.REJECTED) {
                //     me.onCancel();
                // } else {
                // 
                if (memberStatus === Skilltron.model.LearningTeam.TeamMemberStatus.ENROLLED ){
                    me.updateEnrolledMembersCount(me.state.enrolledMembersCount + 1)
                }
                me.setState({
                    teamData: me.state.teamData,
                    memberDetails:updateMemberDetails,
                    updateKey: new Date().valueOf()
                },function(){
                    me.updateRequestedMembers(memberToUpdate);
                });
            }
        });
        updateTeamOperation.submitRequest();
    },

    updateRequestedMembers:function(memberToUpdate){
        var updatedRequests=this.state.requestedMembers.filter(function(member){
            return memberToUpdate.memberId!==member.userId;
        });
        this.setState({
            requestedMembers:updatedRequests
        });
    },

    requestOwnerToJoin: function (e, isJoinAgainOperation) {
        var membersToAdd = [
            {
                teamId: this.state.teamData.teamId,
                memberId: this.props.user.userId,
                memberStatus: Skilltron.model.LearningTeam.TeamMemberStatus.REQUESTED,
                memberRole: Skilltron.model.LearningTeam.TeamMemberRole.MEMBER
            }
        ];
        var me = this;
        var updateMemberDetails=me.state.memberDetails;
        updateMemberDetails.memberStatus = Skilltron.model.LearningTeam.TeamMemberStatus.REQUESTED;
        var addTeamMemberOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/team/addTeamMembers"),
            parameterString: JSON.stringify(membersToAdd),
            callback: function (responseText) {
                var teamData = me.state.teamData;
                teamData.addTeamMember(membersToAdd);
                me.setState({
                    teamData: teamData,
                    memberDetails:updateMemberDetails,
                    viewState: 1,
                    updateKey: new Date().valueOf()
                });
            }
        });
        addTeamMemberOperation.submitRequest({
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
    },

    getRecommendedImages: function () {
        this.setState({
            textForRecommendations: this.state.teamTitle
        })
    },

    renderBreadCrumb: function (isTeamOwner,isDisabled) {
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        var editTeamTitle="";
        var editTeamCtrCls = (isTeamOwner && !isDisabled) ? " ": "non-editable ";
        if(!isLoading){
        if (isTeamOwner && !isDisabled) {
            editTeamTitle = (
                <SkilltronUI.util.EditableExpandingTextAreaControl rows="" ctrCls="input-item team-name-input"
                                                                   value={this.state.teamData.name}
                                                                   onChange={this.onTeamNameChange}
                                                                   readonly={isDisabled}
                                                                   showSpinnerPostEdit={true}
                                                                   placeholder={S.getLocaleText("learningTeams.form.teamNameInputLabelPlaceHolder")}
                                                                   onEditComplete={this.updateTeamTitle}
                                                                   mandatory={true}
                                                                   iconCls="icon-edit"
                                                                   focused={true} maxCharacter={500}/>
            );

        } else {
            editTeamTitle = (
                <div className="input-item team-name-input bold-team-name ">
                    {this.state.teamData.name}
                </div>
            );
        }}
        return (
            <div className={"full-screen-header bread-crumb"}>
                <SkilltronUI.util.BackNavigationControl ctrCls={"close-icon init-poisitioned-backbtn"} onBack={this.onClosingBuzz}/>
                <div className={"source current element {0}".format(editTeamCtrCls)}>{editTeamTitle} </div>
            </div>);
    },

    goToLandingPage: function () {
        var redirectToUrl = this.props.user.getStartPageForUser(this.props.userContext);
        Skilltron.app.AppHelper.navigateToUrl(redirectToUrl);
    },

    
    renderTeamUserListingWidget: function () {
        const {memberDetails,teamData,updateKey} = this.state;
        const {teamId,user} = this.props;
        let queryParams={
            searchText:this.state.searchText,
            limit:10,
            offset: this.state.teamData.memberCollection.length
        };
        if(memberDetails.memberRole===Skilltron.model.LearningTeam.TeamMemberRole.MEMBER){
            queryParams.memberStatus=Skilltron.model.LearningTeam.TeamMemberStatus.ENROLLED;
        }
        var teamUserListingApi=Skilltron.app.AppHelper.getServerUrl("api/teams/{0}/members".format(teamId));
        return <div className="team-listing-wrapper">
                    {this.renderInviteButton()}
                    <SkilltronUI.view.TeamUserListingWidget
                        user={user}
                        key={updateKey}
                        queryParams={queryParams}
                        onRowChecked={this.addUsersInSelection}
                        rowsData={this.getFilteredUsers()}
                        onAddUsersClick={this.inviteMoreMembers}
                        onImportUsers={this.exportUserImportTemplateToExcel}
                        onImportFileSelection={this.promptForImportMembersFileSelection}
                        analyticsColumns={this.getTeamUserListingColumns()}
                        onFetchAllRecordsForSelection={this.getAllUserIdsForSelection}
                        onReportDataFetch={this.reportDataFetch}
                        clearSelectedUsers={this.clearSelectedUsers}
                        isDeletable={memberDetails.memberRole===Skilltron.model.LearningTeam.TeamMemberRole.OWNER || teamData.isApplicableForContentAssignment()}
                        onDelete={this.deleteSelectedUser}
                        allowMultiSelect={memberDetails.memberRole===Skilltron.model.LearningTeam.TeamMemberRole.OWNER || teamData.isApplicableForContentAssignment()}
                        url={teamUserListingApi}/>
                </div>
    },

    reportDataFetch: function(userList) {
        const {teamData} = this.state;
        teamData.memberCollection = userList;
        this.setState({
            teamData: teamData
        });
    },

    updateUserListingWidget: function(me){
        me.setState({
            updateKey: new Date().valueOf()
        })
    },

    deleteSelectedUser: function(data){
        this.onUserRemove(data,this.updateUserListingWidget);
    },

    clearSelectedUsers: function(){
        let updatedTeamData = this.state.teamData;
        updatedTeamData.memberCollection = [];
        this.setState({
            teamData: updatedTeamData,
            updateKey: new Date().valueOf()
        })
    },

    addUsersInSelection: function(selectedUsers) {
        const selectedUserIds = selectedUsers?.map(({data}) => data?.userId);
        this.setState({
            selectedUsers: selectedUserIds
        })
    },

    getAllUserIdsForSelection: function (cb) {
        var me = this;
        cb = cb || Utils.emptyFn;
        var getTeamUsers = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/team/teamMembers/{0}".format(this.props.teamId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var selectedRecords = JSON.parse(responseText);
                console.log(selectedRecords)
                me.setState({
                    selectedUsers: selectedRecords
                },function () {
                    cb(selectedRecords);
                });
            }
        });
        getTeamUsers.submitRequest();
    },

    getFilteredUsers: function () {
        let memberList = [...this.state.teamData.memberCollection];
        return memberList;
    },
    
    getTeamUserListingColumns: function () {
        const {teamData} = this.state;
        const {organizationalMetaDataFields=[]} = this.props.user;
        var columns = [
            {
                key: "userFullName",
                name: S.getLocaleText("common.userFullName"),
                cls: "break-long-text half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "userName",
                name: S.getLocaleText("common.userName"),
                cls: "break-long-text half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            }
        ];
        if(!teamData.isApplicableForContentAssignment())
        {
            columns.push(
                {
                    key: "memberStatus",
                    name: S.getLocaleText("learningTeams.memberStatus"),
                    cls: "break-long-text  half-string-column one-third-string-column",
                    sortable: true,
                    type: Skilltron.model.ColumnType.NUMBER,
                    renderer: data => {
                        return teamData.getStatusForMember(data);
                    }
                },
                {
                    key: "memberRole",
                    name: S.getLocaleText("learningTeams.memberRole"),
                    cls: "break-long-text  half-string-column one-third-string-column",
                    sortable: true,
                    type: Skilltron.model.ColumnType.NUMBER,
                    renderer: ({memberRole}) => {
                        return memberRole === Skilltron.model.LearningTeam.TeamMemberRole.OWNER ? S.getLocaleText("learningTeams.listing.owner.singular") : S.getLocaleText("learningTeams.listing.members.singular") ;
                    }
                })
        }

        if ((organizationalMetaDataFields && organizationalMetaDataFields.length > 0) && teamData.memberCollection.length > 0) {
            const udfColumns = Skilltron.app.UserDefinedFieldHelper.getUdfs(teamData.memberCollection[0], organizationalMetaDataFields)
            columns = columns.concat(udfColumns)
        }
        return columns;
    },

    updateEnrolledMembersCount : function (newEnrolledMembersCount){
        this.setState({
            enrolledMembersCount: newEnrolledMembersCount
        })
    },

    tabViewState: {
        INFOVIEW: 1,
        REQUESTVIEW:2,
        BUZZVIEW:3
    },


});
