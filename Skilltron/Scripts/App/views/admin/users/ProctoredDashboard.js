Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.ProctoredDashboard = React.createClass({
  mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

  getInitialState: function () {
    this.verificationStatusDropdownOptions = [
      {
        value: Skilltron.model.ProctoredVerificationStatus.PENDING_CAPTURE,
        label: S.getLocaleText("admin.proctoredApprovalView.pendingCapture")
      },
      {
        value: Skilltron.model.ProctoredVerificationStatus.PENDING_APPROVAL,
        label: S.getLocaleText("admin.proctoredApprovalView.pendingApproval")
      },
      {
        value: Skilltron.model.ProctoredVerificationStatus.APPROVED,
        label: S.getLocaleText("admin.proctoredApprovalView.approved")
      },
      {
        value: Skilltron.model.ProctoredVerificationStatus.REJECTED,
        label: S.getLocaleText("admin.proctoredApprovalView.rejected")
      },
      {
        value: Skilltron.model.ProctoredVerificationStatus.REQUEST_UPDATE,
        label: S.getLocaleText("admin.proctoredApprovalView.requestUpdate")
      },
    ];
    this.pageSizeOptions = [
      {
        value: 15,
        label: "15"
      },
      {
        value: 25,
        label: "25"
      },
      {
        value: 50,
        label: "50"
      }
    ];

    this.select={
      SELECT_CURRENT_PAGE:1,
      SELECT_ALL:2,
      DESELECT_ALL:3
    }

  const REJECTION_REASONS={
    IDENTITY_MISMATCH: 1,
    LOW_QUALITY: 2,
    UNSUITABLEL: 3,
    NOTFACE: 4,
    OTHERS: 5
  }

  this.optionsForUserRejection=[{
        value: REJECTION_REASONS.IDENTITY_MISMATCH,
        label: S.getLocaleText("admin.proctoredApprovalView.reasonsForRejection.identityMismatch"),
      },
      {
        value: REJECTION_REASONS.LOW_QUALITY,
        label: S.getLocaleText("admin.proctoredApprovalView.reasonsForRejection.lowQuality"),
      },
      {
        value: REJECTION_REASONS.UNSUITABLEL,
        label: S.getLocaleText("admin.proctoredApprovalView.reasonsForRejection.unsuitable"),
      },
      {
        value: REJECTION_REASONS.NOTFACE,
        label: S.getLocaleText("admin.proctoredApprovalView.reasonsForRejection.notFace"),
      },
      {
        value: REJECTION_REASONS.OTHERS,
        label: S.getLocaleText("admin.proctoredApprovalView.reasonsForRejection.others"),
      },
    ]

    this.selectAllOptions=[
      {
        value:1,
        label:S.getLocaleText("admin.proctoredApprovalView.selectCurrentPageUsers")
      },
      {
        value:2,
        label:S.getLocaleText("admin.proctoredApprovalView.selectAllUsers")
      },
      {
        value:3,
        label:S.getLocaleText("admin.proctoredApprovalView.deselectAllUsers")
      }
    ];

    return {
      users: [],
      totalRecords: 0,
      selectedUserIds: [],
      currentVerificationStatus: Skilltron.model.ProctoredVerificationStatus.PENDING_CAPTURE,
      currentPageSize: this.pageSizeOptions[0].value,
      currentPageNumber: 1,
      pagesDropdownOptions: [],
      searchText: "",
      currentSelectAll:1,
      rejectModelShow:false,
      rejectReason: 0,
    }
  },

  componentDidMount: function () {
    this.onLoadProctoredUsers(true);
  },

  getPagesDropdownOptions: function (length) {
    var pagesDropdownOptions = [];
    var totalPages = Math.ceil(length / this.state.currentPageSize);
    for (var i = 1; i <= totalPages; i++) {
      pagesDropdownOptions.push({
        value: i,
        label: i
      });
    }
    return pagesDropdownOptions;
  },

  onLoadProctoredUsers: function (hideLoadingMask) {
    if(!hideLoadingMask){
      Skilltron.app.AppHelper.showLoadingMask({
        text: S.getLocaleText("admin.proctoredApprovalView.loadingUsers")
      });
    }
    var me = this;
    var queryParams = {
      verificationStatus: this.state.currentVerificationStatus,
      offset: this.state.currentPageSize * (this.state.currentPageNumber - 1),
      fetchCount: this.state.currentPageSize,
      searchText: this.state.searchText === "" ? "" : this.state.searchText,
    }
    var getQueryString = "?{0}".format(Skilltron.app.AppHelper.getJoinQueryString(queryParams));
    var getProctoredUsersOfAVerificationStatus = new Heuristix.AjaxCaller({
      serviceUrl: Skilltron.app.AppHelper.getQuizMicroServiceAPIUrl("proctoredquizzes/identityverifications{0}").format(
        getQueryString
      ),
      headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
      callType: Heuristix.AjaxCaller.MethodTypes.GET,
      callback: function (data) {
        var response = JSON.parse(data);
        me.setState({
          users: response.users,
          totalRecords: response.totalRecords,
          loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
          pagesDropdownOptions: me.getPagesDropdownOptions(response.totalRecords)
        }, function () {
          Skilltron.app.AppHelper.hideLoadingMask();
        });
      }
    });
    getProctoredUsersOfAVerificationStatus.submitRequest();
  },

  onChangeVerificationStatusType: function (selectedVerificationStatus) {
    var me = this;
    this.setState({
      currentVerificationStatus: selectedVerificationStatus.value,
        selectedUserIds: [],
        currentPageNumber: 1,
        searchText: ""
    }, function() {
      me.onLoadProctoredUsers();
    })
  },

  onChangeItemPerPage: function (selectedPageSize) {
    var me = this;
    this.setState({
      currentPageSize: selectedPageSize.value,
      currentPageNumber: 1
    }, function() {
      me.onLoadProctoredUsers();
    });
  },

  onToggleUserSelection: function (user, isSelected) {
    this.setState(function (prevState) {
      const selectedUserIds = prevState.selectedUserIds;
      if (isSelected) {
        selectedUserIds.push(user.userId);
      } else {
        selectedUserIds.findAndRemove(function (userId) {
          return userId === user.userId;
        });
      }
      return {
        selectedUserIds: selectedUserIds
      }
    })
  },

  onPrevPage: function () {
    var me = this;
    this.setState({
      currentPageNumber: this.state.currentPageNumber - 1
    }, function(){
      me.onLoadProctoredUsers();
    })
  },

  onNextPage: function () {
    var me = this;
    this.setState({
      currentPageNumber: this.state.currentPageNumber + 1
    }, function() {
      me.onLoadProctoredUsers();
    })
  },

  onChangePageNumber: function (selectedPageNumber) {
    var me = this;
    if (this.state.currentPageNumber !== selectedPageNumber) {
      this.setState({
        currentPageNumber: selectedPageNumber.value
      }, function() {
        me.onLoadProctoredUsers();
      });
    }
  },

  onSelectAllChange(option){
    let value= (option.value===this.select.SELECT_ALL && this.state.totalRecords<=this.state.users.length)? this.select.SELECT_CURRENT_PAGE: option.value;
    switch(value){
      case this.select.SELECT_CURRENT_PAGE:
        this.setState({
          currentSelectAll:option.value,
          selectedUserIds:[...this.state.users.map((user) => user.userId)]
        })
        break;
      case this.select.SELECT_ALL:
        this.onSelectAllPageUsers();
        break;
      case this.select.DESELECT_ALL:
        this.setState({
          selectedUserIds:[]
        })
        break;
    }
  },

  onSelectAllPageUsers(){
    Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("admin.proctoredApprovalView.selectingUsers")});
    this.setState({
      currentSelectAll:this.select.SELECT_ALL
    },()=>{
      let sendNotificationToUsers = new Heuristix.AjaxCaller({
        serviceUrl: Skilltron.app.AppHelper.getQuizMicroServiceAPIUrl("proctoredquizzes/identityverificationsforallusers?verificationStatus={0}".format(this.state.currentVerificationStatus)),
        headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
        callType: Heuristix.AjaxCaller.MethodTypes.GET,
        callback:  (data)=> {
          let response=JSON.parse(data);
          this.setState({
            selectedUserIds:response
          },()=> {
            Skilltron.app.AppHelper.hideLoadingMask();
          })
        }
      });
      sendNotificationToUsers.submitRequest();
    })
    
  },

  onNotifyUsers: function () {
    Skilltron.app.AppHelper.showLoadingMask({
      text: S.getLocaleText("admin.proctoredApprovalView.notifyingUsers")
    });
    var me = this;
    var sendNotificationToUsers = new Heuristix.AjaxCaller({
      serviceUrl: Skilltron.app.AppHelper.getQuizMicroServiceAPIUrl("proctoredquizzes/identityverifications"),
      headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
      callType: Heuristix.AjaxCaller.MethodTypes.POST,
      parameterString: JSON.stringify(this.state.selectedUserIds),
      callback: function (data) {
        me.setState({
          selectedUserIds: []
        })
        Skilltron.app.AppHelper.hideLoadingMask();
      }
    });
    sendNotificationToUsers.submitRequest();
  },

  onApprovingBulkUsers: function () {
    Skilltron.app.AppHelper.showLoadingMask({
      text: S.getLocaleText("admin.proctoredApprovalView.approvingUsers")
    });
    var me = this;
    var approvedUsers = this.state.users.filter(function (user) {
      return this.state.selectedUserIds.includes(user.userId);
    }, this).map(function(user){
      return {
        learnerUserId: user.userId,
        verificationStatus: Skilltron.model.ProctoredVerificationStatus.APPROVED
      }
    });
    var sendNotificationToUsers = new Heuristix.AjaxCaller({
      serviceUrl: Skilltron.app.AppHelper.getQuizMicroServiceAPIUrl("proctoredquizzes/identityverifications"),
      callType: Heuristix.AjaxCaller.MethodTypes.PATCH,
      headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
      parameterString: JSON.stringify(approvedUsers),
      callback: function (data) {
        me.setState({
          selectedUserIds: []
        })
        me.onLoadProctoredUsers();
        Skilltron.app.AppHelper.hideLoadingMask();
      }
    });
    sendNotificationToUsers.submitRequest();
  },

  onRejectingBulkUsers: function () {
    Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("admin.proctoredApprovalView.rejectingUsers")});
    let me = this;
    let rejectReason = me.optionsForUserRejection.find(reason=>reason.value === me.state.rejectReason).label;
    let rejectedUsers = me.state.users.filter( user => me.state.selectedUserIds.includes(user.userId)).map(user=>{
      return {
        learnerUserId: user.userId,
        verificationStatus: Skilltron.model.ProctoredVerificationStatus.REJECTED,
        reason: rejectReason
      }
    });
    var sendNotificationToUsers = new Heuristix.AjaxCaller({
      serviceUrl: Skilltron.app.AppHelper.getQuizMicroServiceAPIUrl("proctoredquizzes/identityverifications"),
      callType: Heuristix.AjaxCaller.MethodTypes.PATCH,
      headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
      parameterString: JSON.stringify(rejectedUsers),
      callback: function (data) {
        me.setState({
          selectedUserIds: [],
          rejectReason: 0,
          rejectModelShow:false
        })
        me.onLoadProctoredUsers();
        Skilltron.app.AppHelper.hideLoadingMask();
      }
    });
    sendNotificationToUsers.submitRequest();
  },

  onRequestUpdateForBulkUsers: function(){
    Skilltron.app.AppHelper.showLoadingMask({
      text: S.getLocaleText("admin.proctoredApprovalView.requestingUpdateForUsers")
    });
    var usersToUpdate = this.state.users.filter(function (user) {
      return this.state.selectedUserIds.includes(user.userId);
    }, this).map(function(user){
      return {
        learnerUserId: user.userId,
        verificationStatus: Skilltron.model.ProctoredVerificationStatus.REQUEST_UPDATE
      }
    });
    var me = this;
    var sendNotificationToUsers = new Heuristix.AjaxCaller({
      serviceUrl: Skilltron.app.AppHelper.getQuizMicroServiceAPIUrl("proctoredquizzes/identityverifications"),
      callType: Heuristix.AjaxCaller.MethodTypes.PATCH,
      headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
      parameterString: JSON.stringify(usersToUpdate),
      callback: function (data) {
        me.setState({
          selectedUserIds: []
        });
        me.onLoadProctoredUsers();
        Skilltron.app.AppHelper.hideLoadingMask();
      }
    });
    sendNotificationToUsers.submitRequest();
  },

  onClearSearch: function () {
    var me = this;
    this.setState({
      searchText: ""
    }, function (){
      me.onLoadProctoredUsers();
    });
  },

  onChangeText: function (e) {
    var value = e.currentTarget.value;
    this.setState({
      searchText: value
    })
  },

  onSubmitSearch: function (e) {
    e.preventDefault();
    this.onLoadProctoredUsers();
  },

  showFetchingMessage: function () {
    return this.getCenteredMessageDisplay("", S.getLocaleText("common.loadingUsers"), true);
  },

  showData: function () {
    return (
      <div className="proctored-dashboard">
        <div className="header">
          <span className="title">
            {S.getLocaleText("admin.proctoredApprovalView.title")}
          </span>
          <SelectControl
            key={"proctored-identity-verification-type-dropdown"}
            clearable={false}
            searchable={false}
            value={this.state.currentVerificationStatus}
            disabled={false}
            placeholder={S.getLocaleText("common.selectLabel")}
            onChange={this.onChangeVerificationStatusType}
            options={this.verificationStatusDropdownOptions}
            className={"proctored-type-dropdown"}
          />
          <div className="right-column">
            <div className="search-container">
              <form className="search-form" onSubmit={this.onSubmitSearch}>
                <AppButton buttonCls="search-button" buttonIconCls="icon-search" clickHandler={this.onSubmitSearch} />
                 <input type="text"
                    placeholder={S.getLocaleText("widgets.userSelectionWidget.searchUserLabel")}
                    className="proctored-search-input"
                    onChange={this.onChangeText}
                    value={this.state.searchText} />
              </form>
              {/* <AppButton buttonCls="user-search-clear" buttonIconCls="corp-close-icon"
                  clickHandler={this.onClearSearch} isNewIcon
                /> */}
            </div>
          </div>
        </div>
          <div className="full-grid-container">
              {this.state.users.length > 0 && this.renderSelectAll()}
              <Scrollbars>
                {this.renderUsers()}
              </Scrollbars>
              {this.state.users.length > 0 && this.renderBottomBar()}
          </div>
        {this.renderVerificationStatusActions()}
        {this.state.rejectModelShow && this.renderRejectReasonModel()}
      </div>
    );
  },

  showEmptyData: function () {
    return null;
  },

  renderVerificationStatusActions: function () {
    // Disable actions if no user is selected
    var toRender = null;
    switch (this.state.currentVerificationStatus) {
      case Skilltron.model.ProctoredVerificationStatus.PENDING_CAPTURE:
      case Skilltron.model.ProctoredVerificationStatus.REJECTED:
      case Skilltron.model.ProctoredVerificationStatus.REQUEST_UPDATE:
        toRender = (
          <AppButton
            buttonLabel={S.getLocaleText("admin.proctoredApprovalView.notifyUsers").format(this.state.selectedUserIds.length)}
            buttonCls="text-uppercase"
            disabled={this.state.selectedUserIds.length === 0}
            clickHandler={this.onNotifyUsers} />
        );
        break;
      case Skilltron.model.ProctoredVerificationStatus.PENDING_APPROVAL:
        toRender = (
          <div className="multiple-items">
            <AppButton
              buttonLabel={S.getLocaleText("admin.proctoredApprovalView.rejectUsers").format(this.state.selectedUserIds.length)}
              buttonCls="text-uppercase secondary-button"
              disabled={this.state.selectedUserIds.length === 0}
              clickHandler={this.onRejectModalOpen} />
            <AppButton
              buttonLabel={S.getLocaleText("admin.proctoredApprovalView.approveUsers").format(this.state.selectedUserIds.length)}
              buttonCls="text-uppercase"
              disabled={this.state.selectedUserIds.length === 0}
              clickHandler={this.onApprovingBulkUsers} />
          </div>
        );
        break;
      case Skilltron.model.ProctoredVerificationStatus.APPROVED:
        toRender = (
          <AppButton
            buttonLabel={S.getLocaleText("admin.proctoredApprovalView.requestUpdateForUsers").format(this.state.selectedUserIds.length)}
            buttonCls="text-uppercase"
            disabled={this.state.selectedUserIds.length === 0}
            clickHandler={this.onRequestUpdateForBulkUsers} />
        );
        break;
    }
    return (
      <div
        className="verification-status-container">
        {toRender}
      </div>
    );
  },

  getSelectAllOptions(){
    let selectAllOptions= [...this.selectAllOptions];
    if(!this.state.selectedUserIds.length){
      selectAllOptions.pop();
    }
    return selectAllOptions.map((op)=>{
      if(op.value==this.select.SELECT_ALL){
          return {...op,label:op.label.format(this.state.totalRecords)}
      }
      return op;
    });
  },

  renderSelectAll() {
    var isAllUsersSelected = this.state.currentSelectAll==this.select.SELECT_CURRENT_PAGE?this.state.users.every(user=>this.state.selectedUserIds.includes(user.userId)):this.state.totalRecords==this.state.selectedUserIds.length;
    return (
      <div className="internal-header">
        <div className="select-all-container">
          <div className="select-all-checkbox">
            <SkilltronUI.util.Checkbox disabled={false} checked={isAllUsersSelected} onCheckboxChange={check=>this.onSelectAllChange({value:check?this.select.DESELECT_ALL:this.state.currentSelectAll})} />
          </div>
        <SelectControl
              key={"select-all-dropdown"}
              clearable={false}
              searchable={false}
              value={this.state.currentSelectAll}
              disabled={false}
              placeholder={S.getLocaleText("admin.proctoredApprovalView.selectedUser"+(this.state.selectedUserIds.length<2?"":"s")).format(this.state.selectedUserIds.length)}
              onChange={e=>this.onSelectAllChange(e)}
              options={this.getSelectAllOptions()}
            />
        </div>
      </div>
    );
  },

  renderUsers: function () {
    var toRender = null;
    if (this.state.users.length > 0) {
      toRender = (
        this.state.users.map(function (user) {
          var isSelected = this.state.selectedUserIds.includes(user.userId);
          return (
            <SkilltronUI.view.admin.ProctoredDashboardItem
              key={user.userId}
              user={user}
              onToggle={this.onToggleUserSelection} isSelected={isSelected}
              verificationStatus={this.state.currentVerificationStatus}
            />
          );
        }, this)
      );
    } else {
      toRender = this.getCenteredMessageDisplay("", S.getLocaleText("admin.proctoredApprovalView.noUsersFound"), false);
    }

    return (
      <div className="user-grid">
        {toRender}
      </div>
    );
  },

  renderBottomBar: function () {
    var canNavigateToNextPage = this.state.currentPageNumber < this.state.pagesDropdownOptions.length;
    var canNavigateToPreviousPage = this.state.currentPageNumber > 1;
    var noOfItemsInPage = (this.state.currentPageSize * this.state.currentPageNumber) > this.state.totalRecords ? this.state.totalRecords : (this.state.currentPageSize * this.state.currentPageNumber);
    return (
      <div className="internal-footer">
        <div className="wrapper">
          <div className="wrapper-inner">
            <span className="per-page-title">
              {S.getLocaleText("admin.proctoredApprovalView.itemsPerPage")}
            </span>
            <SelectControl
              key={"total-items-per-page-dropdown"}
              clearable={false}
              searchable={false}
              value={this.state.currentPageSize}
              disabled={false}
              placeholder={S.getLocaleText("common.selectLabel")}
              onChange={this.onChangeItemPerPage}
              options={this.pageSizeOptions}
              className={"total-items-per-page"}
            >
            </SelectControl>
          </div>
          <span className="total-items">
            {"{0} - {1} of {2} {3}".format(
              (this.state.currentPageSize * (this.state.currentPageNumber - 1)) + 1,
              noOfItemsInPage,
              this.state.totalRecords,
              this.state.totalRecords === 1 ? S.getLocaleText("admin.proctoredApprovalView.item") : S.getLocaleText("admin.proctoredApprovalView.items"))}
          </span>
        </div>
        <div className="total-page-container">
          <SelectControl key={"dropdown"} clearable={false}
            searchable={false}
            value={this.state.currentPageNumber}
            disabled={false}
            placeholder={S.getLocaleText("common.selectLabel")}
            onChange={this.onChangePageNumber}
            options={this.state.pagesDropdownOptions}
            className={"page-number"}
          >
          </SelectControl>
          <span className="total-pages">
            {"of {0} {1}".format(this.state.pagesDropdownOptions.length,
              this.state.pagesDropdownOptions.length > 1 ? 
              S.getLocaleText("admin.proctoredApprovalView.pages") : S.getLocaleText("admin.proctoredApprovalView.page"))}
          </span>
          <div className="page-actions backward">
            <AppButton buttonCls="left-button navigation-btn proctored-prev-page" buttonIconCls="icon-next-resp" isNewIcon={true} clickHandler={this.onPrevPage}
            disabled={!canNavigateToPreviousPage} />
          </div>
          <div className="page-actions">
          <AppButton buttonCls="right-button navigation-btn proctored-next-page" buttonIconCls="icon-next-resp" isNewIcon={true} clickHandler={this.onNextPage}
            disabled={!canNavigateToNextPage} />
            </div>
        </div>
      </div>
    );
  },

  onRejectReasonChange(reason){
    this.setState({
        rejectReason: reason.value,
    });
  },

  onRejectModalClose(){
    this.setState({
      rejectReason: 0,
      rejectModelShow:false
    })
  },

  onRejectModalOpen(){
    this.setState({
      rejectModelShow:true
    })
  },

  renderRejectReasonModel(){
    return (
        <div className="modal">
            <div className="reason-modal">
                <div className="modal-heading">
                    {S.getLocaleText("admin.proctoredApprovalView.reasonForRejection")}
                    <AppButton
                    buttonIconCls="corp-close-icon"
                    isNewIcon={true}
                    clickHandler={this.onRejectModalClose}
                    />
                </div>
                <div className="modal-body">
                    <SkilltronUI.util.RadioGroup
                        className="skill-mapping-users-radio-group"
                        onChange={this.onRejectReasonChange}
                        value={this.state.rejectReason}
                        options={this.optionsForUserRejection}
                    />
                </div>
                <div className="modal-footer">
                    <AppButton
                        buttonLabel={S.getLocaleText("admin.proctoredApprovalView.reject")}
                        disabled={!this.state.rejectReason}
                        clickHandler={this.onRejectingBulkUsers}
                    />
                </div>
            </div>
        </div>
    );
  }
});