Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.DraggableThumbnail = React.createClass({
    mixins: [SortableMixin],
    sortableOptions: {
        handle: ".element-thumbnail",
        disabled: false,
        model: "elementCollection",
        ghostClass: 'reorder-ghost',
        ref: "itemcollection",
        group: {name: "sample"},
        forceFallback: Heuristix.BrowserDetect.isFirefox()
    },

    propTypes: {
        previewLabel: React.PropTypes.string,
        elementCollection: React.PropTypes.array,
        onModuleReorder: React.PropTypes.func,
        onRemove: React.PropTypes.func,
        isRearrangeAllowed: React.PropTypes.bool,
        canRemoveModule: React.PropTypes.bool,
        ctrCls: React.PropTypes.string,
        canDisplaySelectedThumbnails: React.PropTypes.bool,
        onDragStart: React.PropTypes.func,
        shouldRemoveAfterDragging: React.PropTypes.bool,
        onRemoveModule: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            previewLabel: "",
            elementCollection: [],
            onModuleReorder: Utils.emptyFn,
            onRemove: Utils.emptyFn,
            isRearrangeAllowed: false,
            canRemoveModule: false,
            ctrCls: "",
            canDisplaySelectedThumbnails: false,
            onDragStart: Utils.emptyFn,
            shouldRemoveAfterDragging: false,
            onRemoveModule: Utils.emptyFn
        };
    },


    getInitialState: function () {
        return {
            searchText: "",
            showDeleteConfirmation: false
        };
    },

    handleStart: function (e) {
        var initialPosition = e.oldIndex + 1;
        var moduleId = parseInt(e.item.getAttribute("data-module"));

        var moduleData = this.props.elementCollection.find(function (item) {
            return (item.moduleId === moduleId);
        });
    },

    handleEnd: function (e) {
        var initialPosition = e.oldIndex + 1,
            newPosition = e.newIndex + 1;
        console.log(initialPosition, newPosition);
    },

    render: function () {
        return (
            <div className={"journey-overview {0}".format(this.props.ctrCls)}>
                <div className="bottom-overview-title">
                    {this.props.previewLabel}
                </div>
                {this.displayJourneyThumbnails()}
            </div>
        );
    },

    displayJourneyThumbnails: function () {
        var elementCollection = [];
        var me = this;

        var searchText = this.state.searchText.trim().toLowerCase();
        var modulesToDisplay = this.props.elementCollection.filter(function (moduleData) {
            return searchText.length === 0 || moduleData.name.toLowerCase().includes(searchText);
        }, this);

        modulesToDisplay.forEach(function (moduleData, i) {
            if(moduleData.classRoomBatches.length > 0 && moduleData.moduleBatches.length === 0) {
                moduleData.moduleBatches = moduleData.classRoomBatches;
            }

            elementCollection.push(<div data-module={moduleData.moduleId} key={moduleData.moduleId}
                                        className={"element-thumbnail"}>
                <SkilltronUI.view.skilldetail.CorporateTrainerModuleItem
                    key={moduleData.moduleId}
                    ref="card"
                    key={moduleData.moduleId}
                    editable={true}
                    skillId={moduleData.skillId}
                    user={this.props.user}
                    userContext={this.props.userContext}
                    moduleData={moduleData}
                    onModuleClick={Utils.emptyFn}
                    itemIndex={moduleData.moduleId}
                    isJourneyView={true}
                    onDelete={this.throwDeleteConfirmation}
                    activeModule={false}
                    isLoading={false}
                />
            </div>)
        }, this);


        return (
            <div className={"right-pane {0}".format( this.props.elementCollection.length === 0 ? "hide-list" : "")}>
                <div className={"search-header"}>
                    <div className={"header"}>
                        {"{0} for Journey".format(S.getLocaleText("common.modules"))}
                    </div>
                    <div className={"search"}>
                        <SkilltronUI.util.ExpandingSearchBox
                            value={this.state.searchText}
                            isLoading={false}
                            onChange={this.onSearchTextChange}
                            isClearable={true}
                            onClear={this.clearSearch}
                            placeholder={"Search for {0}".format(S.getLocaleText("common.modules"))}
                            noCollapse={true}
                            isExpanded={true}/>
                    </div>
                </div>
                <div className={"non-sequenced-modules"}>
                    <Scrollbars>
                        <div className="journey-element-collection" ref="itemcollection">
                            {elementCollection}
                        </div>
                    </Scrollbars>
                </div>
                {this.renderDeleteConfirmation()}
            </div>
        );
    },

    onSearchTextChange: function (e) {
        this.setState({
            searchText: e.target.value
        });
    },

    clearSearch: function () {
        this.setState({
            searchText: ""
        });
    },

    throwDeleteConfirmation: function (moduleId) {
        this.setState({
            showDeleteConfirmation:true,
            moduleIdToDelete: moduleId
        });
    },

    hideDeleteConfirmation: function () {
        this.setState({
            showDeleteConfirmation:false,
            moduleIdToDelete: null
        });
    },

    renderDeleteConfirmation: function () {
        if (!this.state.showDeleteConfirmation) {
            return "";
        }
        return (
            <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"new-delete-box delete-confirm-box"}
                                                                 displayNoButton={true}
                                                                 yesButtonText={S.getLocaleText("common.proceed")}
                                                                 noButtonText={S.getLocaleText("common.cancelButton")}
                                                                 onCancel={this.hideDeleteConfirmation}
                                                                 onSubmit={this.deleteModule}
                                                                 messageText={S.getLocaleText("skillDetailedView.journey.moduleRemovalWarning")}/>
            </SkilltronUI.util.LocalizedOverlay>);
    },

    deleteModule: function () {
        this.props.onRemoveModule(this.state.moduleIdToDelete);
        this.hideDeleteConfirmation();
    }
});
