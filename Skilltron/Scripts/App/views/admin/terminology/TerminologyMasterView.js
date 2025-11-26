const { default: AlertDialog } = require("../../../components/disprz-components/AlertDialog");
const debounce = require("lodash/debounce");

const TYPES = {
    SUCCESS:"success",
    WARNING:"warning",
}
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.TerminologyMasterView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object.isRequired
    },

    getDefaultProps: function () {
        return {
            ctrCls: ""
        };
    },

    getInitialState: function () {
        return {
            viewState: 1, // 1 - Normal State, 2 - Data Saved state
            userLocale: Skilltron.app.AppHelper.getUserLocale(),
            terminologyInfoString: "",
            terminologyInfoItems: null,
            hasUnsavedChanges: false,
            originalTerminologyData: null
        }
    },

    componentWillMount: function() {
        this.debouncedCheckForChanges = debounce(this.checkForChanges, 300);
    },

    componentWillUnmount: function() {
        window.removeEventListener('popstate', this.handleBrowserBackButton);
        window.removeEventListener('beforeunload', this.handleBeforeUnload);
        if (this.debouncedCheckForChanges && this.debouncedCheckForChanges.cancel) {
            this.debouncedCheckForChanges.cancel();
        }
    },

    componentDidMount: function () {
        var me = this;
        var getTerminologyInformation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/getTerminologyInformation"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                if (!data) {
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                        terminologyInfoItems: []
                    });
                    return;
                }
                var terminologyInfo = JSON.parse(data), terminologyInfoItems = [];
                var terminologyInfoForUserLocale = terminologyInfo[me.state.userLocale];

                if (!terminologyInfoForUserLocale || !terminologyInfoForUserLocale.length) {
                    console.info("No terminology info found for your current locale {0}. ".format(me.state.userLocale +
                        "Using config for 'en' as default template."));
                    terminologyInfo[me.state.userLocale] = JSON.parse(JSON.stringify(terminologyInfo["en"]));
                    terminologyInfoForUserLocale = terminologyInfo[me.state.userLocale];
                    data = JSON.stringify(terminologyInfo);
                }

                terminologyInfoForUserLocale.forEach(function (terminologyInfoItem) {
                    terminologyInfoItems.push(new Skilltron.model.admin.TerminologyItem(terminologyInfoItem));
                });

                me.setState({
                    terminologyInfoString: data,
                    loadingState: terminologyInfoItems.length === 0 ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    terminologyInfoItems: terminologyInfoItems,
                    originalTerminologyData: JSON.stringify(terminologyInfoItems)
                });
            }
        });
        getTerminologyInformation.submitRequest();

        window.history.pushState({ page: "terminology" }, document.title, window.location.href);
        window.addEventListener('popstate', this.handleBrowserBackButton);
        window.addEventListener('beforeunload', this.handleBeforeUnload);
    },

    handleBeforeUnload: function(e) {
        if (this.state.hasUnsavedChanges) {
            e.preventDefault();
            e.returnValue = '';
            return '';
        }
    },

    handleBrowserBackButton: function(e) {
        if (this.canNavigateAway()) {
            this.props.goBack(true);
        }else {
            window.history.pushState({ page: "terminology" }, document.title, window.location.href);
        }
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("admin.terminology.fetchingMessage");
        return this.getCenteredMessageDisplay(this.props.ctrCls, message, true);
    },

    showEmptyData: function () {
        var message = S.getLocaleText("admin.terminology.noTerminology");
        return this.getCenteredMessageDisplay("col-xs-12 live-monitor-section",
            <div>
                <AppIcon ctrCls="live-classes-icon" iconCls="icon-terminology"/>
                {message}
            </div>);
    },

    showAlertDialog : function (type,title,message,) {
        let dialogProps;
        if(type === TYPES.SUCCESS) {
            dialogProps = {
                onPositive:() => {
                    Skilltron.app.AppHelper.hideUserAlert();
                },
                positiveText: S.getLocaleText('common.okay!'),
            }
        }
        else{
            dialogProps = {
                onNegative:() => {
                    Skilltron.app.AppHelper.hideUserAlert();
                },
                onPositive:() => {
                    this.props.goBack(true);
                    setTimeout(() => { Skilltron.app.AppHelper.hideUserAlert() },100);
                },
                negativeText: S.getLocaleText('common.cancelButton'),
                positiveText: S.getLocaleText('admin.terminology.proceedBack'),
            }
        };

        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                    <AlertDialog
                        isVisible={true}
                        content={
                            <div>
                                <p>{message}</p>
                            </div>
                        }
                        isDismissible={true}
                        title={title}
                        type={type}
                        uniqueId={1745785920346}
                        bodyCtrCls={"retired-modules-info"}
                        {...dialogProps}
                    />
                </SkilltronUI.util.LocalizedOverlay>)
        });
    },

    showData: function () {
        var terminologyInfo = [];

        var terminologyInfoItems = this.filterTerminologyInfoItemsByClientSegment();
        terminologyInfoItems.forEach(function (terminologyInfoItem, index) {
            // Removing term_skill_full from UI, since its not needed anymore
            if (terminologyInfoItem.itemIdentifier === "term_skill_full") {
                return;
            }
            terminologyInfo.push(
                <li className="input-item terminology-item-row" key={terminologyInfoItem.itemIdentifier}>
                    <div className="label-text item-name">{terminologyInfoItem.itemName}</div>
                    <div className="item-details">
                        <SkilltronUI.util.RequiredField ctrCls="half-width">
                            <input type="text" value={terminologyInfoItem.singularForm}
                                   onChange={this.changeSingularForm}
                                   data-itemidentifier={terminologyInfoItem.itemIdentifier}
                                   maxLength="25"/>
                        </SkilltronUI.util.RequiredField>
                        <SkilltronUI.util.RequiredField ctrCls="half-width">
                            <input type="text" value={terminologyInfoItem.pluralForm}
                                   onChange={this.changePluralForm}
                                   data-itemidentifier={terminologyInfoItem.itemIdentifier}
                                   maxLength="25"/>
                        </SkilltronUI.util.RequiredField>
                        <div
                            className="example-text">{S.getLocaleText("admin.terminology.egTerminologies").format(terminologyInfoItem.examples.join(", "))}</div>
                    </div>
                </li>);
        }, this);

        var buttons = [];
        buttons.push(
            <AppButton
             buttonLabel="common.saveButton"
             buttonCls="action"
             buttonIconCls="icon-save"
             clickHandler={this.saveTerminologyChanges}
             disabled={!this.canSave() || !this.state.hasUnsavedChanges} 
             key={2}
             />);


        var ctrCls = this.props.ctrCls + "col-xs-12 col-sm-offset-1 col-sm-10 col-lg-offset-2 col-lg-8 " +
            "terminology-master data-input-form";
        return (
            <div className={ctrCls}>
                <div className="form-heading">{S.getLocaleText("admin.terminology.title")}</div>
                <div className="terminology-header-row">
                    <div className="label-text item-name">&nbsp;</div>
                    <div className="item-details">
                        <div
                            className="label-text half-width">{S.getLocaleText("admin.terminology.singularHeading")}</div>
                        <div
                            className="label-text half-width">{S.getLocaleText("admin.terminology.pluralHeading")}</div>
                    </div>
                </div>
                <Scrollbars>
                    <ul className="terminology-items-list">
                        {terminologyInfo}
                    </ul>
                </Scrollbars>
                <div className="button-container text-center">
                    {buttons}
                </div>
            </div>
        );
    },

    canNavigateAway: function() {
        if (this.state.hasUnsavedChanges) {
            this.showAlertDialog(TYPES.WARNING,S.getLocaleText("admin.terminology.unsavedChanges"), S.getLocaleText("admin.terminology.backNavigationConfirmationMsg"))
        }
        return !this.state.hasUnsavedChanges;
    },

    filterTerminologyInfoItemsByClientSegment: function () {
        var termTypesForClientSegment = this.props.user.isK12Segment() ?
            Skilltron.app.TerminologyHelper.getK12TermTypes() : Skilltron.app.TerminologyHelper.getCorpTermTypes();

        return this.state.terminologyInfoItems.filter(function (t) {
            return termTypesForClientSegment.contains(t.itemIdentifier);
        });
    },

    backToForm: function () {
        this.setState({
            viewState: 1
        });
    },

    saveTerminologyChanges: function () {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("admin.terminology.saveTerminologyInProgress")});

        var dataToSave = JSON.parse(this.state.terminologyInfoString);
        dataToSave[this.state.userLocale] = this.state.terminologyInfoItems;

        var me = this;
        var saveOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/saveTerminologyInformation"),
            parameterString: JSON.stringify(dataToSave),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = JSON.parse(data);
                me.setState({
                    hasUnsavedChanges: false,
                originalTerminologyData: JSON.stringify(me.state.terminologyInfoItems)
                }, function () {
                    Skilltron.app.TerminologyHelper.init(JSON.stringify(dataToSave), Skilltron.app.AppHelper.getUserLocale(), Skilltron.app.AppHelper.getAdditionalTerminologyItemsForTrainerSkillV2(me.props.user.isTrainerSkillsViewV2Enabled()));
                });
                me.showAlertDialog(TYPES.SUCCESS,S.getLocaleText("admin.terminology.changesSavedTitle"),S.getLocaleText("admin.terminology.changesSavedMsg"));
            }
        });
        saveOperation.submitRequest();
    },

    changeSingularForm: function (e) {
        var value = e.currentTarget.value,
            itemIdentifier = e.currentTarget.getAttribute("data-itemidentifier");

        var terminologyInfoItem = this.state.terminologyInfoItems.find(function (t) {
            return t.itemIdentifier === itemIdentifier;
        });
        terminologyInfoItem.setSingularForm(value);
        this.debouncedCheckForChanges();
        this.setState({
            terminologyInfoItems: this.state.terminologyInfoItems
        });
    },

    changePluralForm: function (e) {
        var value = e.currentTarget.value,
            itemIdentifier = e.currentTarget.getAttribute("data-itemidentifier");

        var terminologyInfoItem = this.state.terminologyInfoItems.find(function (t) {
            return t.itemIdentifier === itemIdentifier;
        });
        terminologyInfoItem.setPluralForm(value);
        this.debouncedCheckForChanges();
        this.setState({
            terminologyInfoItems: this.state.terminologyInfoItems
        });
    },

    
    checkForChanges: function() {
        const currentData = JSON.stringify(this.state.terminologyInfoItems);
        const hasChanges = currentData !== this.state.originalTerminologyData;     
        this.setState({
            hasUnsavedChanges: hasChanges
        });
    },

    canSave: function () {
        var canSave = true;
        var terminologyInfoItems = this.filterTerminologyInfoItemsByClientSegment();
        terminologyInfoItems.forEach(function (terminologyItem) {
            if (terminologyItem.singularForm.trim() === "" || terminologyItem.pluralForm.trim() === "") {
                canSave = false;
            }
        });
        return canSave;
    }

});
