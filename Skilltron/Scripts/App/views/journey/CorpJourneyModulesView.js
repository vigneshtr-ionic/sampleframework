Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.CorpJourneyModulesView = React.createClass({
    mixins: [SortableMixin],

    sortableOptions: {
        handle: ".element-thumbnail",
        disabled: false,
        model: "sequencedJourneyModules",
        ghostClass: 'reorder-ghost',
        ref: "itemcollection",
        group: {name: "sample"},
        forceFallback: Heuristix.BrowserDetect.isFirefox()
    },

    propTypes: {
        ctrCls: React.PropTypes.string,
        journeyData: React.PropTypes.object.isRequired,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        sequencedJourneyModules: React.PropTypes.array,
        updateJourneyElements: React.PropTypes.func,
        updateElementLocally: React.PropTypes.func,
        onRemoveModule: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            sequencedJourneyModules: [],
            updateJourneyElements: Utils.emptyFn,
            updateElementLocally: Utils.emptyFn,
            onRemoveModule: Utils.emptyFn
        }
    },


    getInitialState: function () {
        return {
            showDeleteConfirmation: "",
            moduleToDelete: null
        };
    },

    handleStart: function (e) {
        var initialPosition = e.oldIndex + 1;
        var moduleId = parseInt(e.item.getAttribute("data-module"));

        var moduleData = this.props.journeyData.journeyElements.find(function (item) {
            return (item.moduleId === moduleId);
        });

    },

    handleEnd: function (e) {
        var moduleId = parseInt(e.item.getAttribute("data-module"));
        var moduleData = this.props.journeyData.journeyElements.find(function (item) {
            return (item.moduleId === moduleId);
        });

        this.updateCollectionOrder(e.newIndex, moduleData);
    },

    handleAdd: function (e) {
        var moduleId = parseInt(e.item.getAttribute("data-module"));
        var moduleData = this.props.journeyData.journeyElements.find(function (item) {
            return (item.moduleId === moduleId);
        });
        this.updateCollectionOrder(e.newIndex, moduleData);
        e.stopPropagation();
    },

    updateCollectionOrder: function (index, module) {
        var elementCollection = this.props.sequencedJourneyModules;
        var existingIndex = elementCollection.findIndex(function (element) {
            return element.moduleId === module.moduleId;
        });
        if (existingIndex !== -1) {
            elementCollection.splice(existingIndex, 1);
        }
        elementCollection.splice(index, 0, module);
        elementCollection.forEach(function (element, position) {
            element.setModuleOrder(position + 1);
        });
        this.props.updateElementLocally();
    },

    render: function () {
        var journeyFlow = "";
        var journeyMsg = "";
        if(this.props.journeyData.isRigidJourney()) {
            journeyFlow = S.getLocaleText("skillDetailedView.journey.rigidJourney");
            journeyMsg = S.getLocaleText("skillDetailedView.journey.rigidJourneyDropMsg");
        } else {
            journeyFlow = S.getLocaleText("skillDetailedView.journey.flexibleJourney");
            journeyMsg = S.getLocaleText("skillDetailedView.journey.flexibleJourneyDropMsg");
        }

        return <div className={"left-pane {0}".format(this.props.sequencedJourneyModules.length > 0 ? "half-width" : "" )}>
            <div className={"drag-drop-header"}>
                <div className={"journey-flow"}>
                    {journeyFlow}
                </div>
                <div className={"jounrey-info"}>
                    {journeyMsg}
                </div>
            </div>
            {this.renderDroppableSequencerContainer()}
            {this.renderDeleteConfirmation()}
        </div>
    },

    renderDroppableSequencerContainer: function () {
        var me = this;
        var toRender = "";
        toRender = (
            <div className="droppable-container">
                { this.renderSequencedModules()}
            </div>
        )
        return toRender;
    },


    renderSequencedModules: function () {
        var me = this;
        var renderModule = function (module, key) {
            var moduleDetails = me.getModuleNameAndImage(module);
            var moduleTypeText = moduleDetails.name;
            var imageUrl = module.moduleImageUrl || moduleDetails.image;
            return (
                <li className="module-item-ctr element-thumbnail" key={module.moduleId} data-module={module.moduleId}>
                    <div className="module-order-num">{key + 1}</div>
                    <div className={"module-item"}>
                        <div className="module-type-info activity-type-image text-center">
                            <SkilltronUI.util.SlickImage ctrCls={"module-image"}
                                                         imageUrl={imageUrl}/>
                        </div>
                        <div className={"module-name-container"}>
                            <div className="module-info">
                                <div className={"module-name"} title={module.name}>{module.name}</div>
                                <SkilltronUI.util.AppTag ctrCls={"module-type type-tag "}
                                                         title={moduleTypeText}/>
                                {me.getDueDateContentBasedOnType(module)}
                            </div>
                        </div>
                        <div className={"action-btns"}>
                            <AppButton buttonCls="move-icon" buttonIconCls="corp-icon-move-18" isNewIcon={true}/>
                            <AppButton buttonCls="unsequence-btn" buttonIconCls="icon-trash"
                                       clickHandler={me.showDeleteConfirmation.bind(null,module)}/>
                        </div>
                    </div>
                </li>
            )
        };
        var sequencedModules = this.props.sequencedJourneyModules.sort(function(a, b){return a.orderNo - b.orderNo});
        var modules = [];
        var isAllModulesSequenced = this.props.sequencedJourneyModules.length === this.props.journeyData.journeyElements.length;
        if(sequencedModules.length > 0) {
            modules = sequencedModules.map(function (activity, index) {
                return renderModule(activity, index);
            });
            if(!isAllModulesSequenced) {
                var mockItem = <li className="module-item-ctr ">
                    <div className="module-order-num">{this.props.sequencedJourneyModules.length + 1}</div>
                    <div className={"module-item mock-item"}>
                        {S.getLocaleText("common.dragAndDropMsg")}
                    </div>
                </li>
                modules.push(mockItem);
            }
        } else {
            modules.push(<li className={"drag-msg"}>{S.getLocaleText("common.dragAndDropMsg")}</li>)
        }

        return (
            <Scrollbars>
                <div className={"selected-module "}>
                    <ul className={"module-sewuence {0}".format(sequencedModules.length === 0 ? "empty-list" : "")} ref={"itemcollection"}>
                        {modules}
                    </ul>
                </div>
            </Scrollbars>
        );
    },


    getModuleNameAndImage: function (module) {
        var details = Skilltron.model.skill.SkillModule.getModuleTypesAndNames();

        var detail = details.find(function (item) {
            return item.moduleType === module.moduleType
        }, this);

        return {
            name: detail.typeName,
            image: detail.defaultImagePlaceHolder
        }
    },

    showDeleteConfirmation: function (module) {
        this.setState({
            showDeleteConfirmation: true,
            moduleToDelete: module
        })
    },

    hideDeleteConfirmation: function () {
        this.setState({
            showDeleteConfirmation: false,
            moduleToDelete: null
        })
    },

    renderDeleteConfirmation: function () {
        var toDisplay = "";
        if (this.state.showDeleteConfirmation) {
            var journeyMsg = S.getLocaleText("skillDetailedView.journey.moduleRemovalWarning");
            toDisplay = (
                <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                    <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"new-delete-box delete-confirm-box"}
                                                                     displayNoButton={true}
                                                                     yesButtonText={S.getLocaleText("common.proceed")}
                                                                     noButtonText={S.getLocaleText("common.cancelButton")}
                                                                     onSubmit={this.unsequenceItem.bind(null,this.state.moduleToDelete)}
                                                                     onCancel={this.hideDeleteConfirmation}
                                                                     messageText={journeyMsg}/>
                </SkilltronUI.util.LocalizedOverlay>);
        }

        return toDisplay;
    },



    unsequenceItem: function (module) {
        var elementCollection = this.props.sequencedJourneyModules;
        elementCollection = elementCollection.filter(function (element) {
            return element.moduleId !== module.moduleId;
        });

        elementCollection.forEach(function (element, position) {
            element.setModuleOrder(position + 1);
        });

        this.props.journeyData.journeyElements =  this.props.journeyData.journeyElements.filter(function (element) {
            return element.moduleId !== module.moduleId;
        });

        if(module.isSaved) {
            this.props.onRemoveModule();
        } else {
            this.props.updateElementLocally();
        }
        this.hideDeleteConfirmation();
    },


    getDueDateContentBasedOnType: function (moduleData) {
        if (moduleData.matchedActivityName  && !this.props.isLoading) {
            return (
                <div className="activity-name-match">
                    <span className={"name-label"}>{S.getLocaleText("common.activity")}: </span>
                    <span className={"name-text"}>{moduleData.matchedActivityName}</span>
                </div>);
        }

        switch(moduleData.moduleType){
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                return this.renderDueDateForSelfPaced(moduleData);
            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                return this.renderDueDateForClassroom(moduleData);
            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                return this.renderDueDateForLive(moduleData);
            default:
                return "";
        }
    },

    renderDueDateForSelfPaced:function(moduleData){
        var dueDateStatistic="";
        if (moduleData.isDraft()) {
            dueDateStatistic = S.getLocaleText("skillDetailedView.creation.setDueDatePublish");
        } else {
            if (moduleData.moduleDueDate) {
                var dueDateMoment = moment(moduleData.moduleDueDate).format(Skilltron.app.StaticDataHelper.getReportDateFormat());
                dueDateStatistic = S.getLocaleText("skillDetailedView.listing.dueOn").format(dueDateMoment);
            }
        }
        var dueDateContent = dueDateStatistic ? this.showModuleStatistic("corp-icon-due-18", dueDateStatistic,"due-date",true) : "";
        return dueDateContent;
    },

    renderDueDateForClassroom:function(moduleData){
        if(this.props.fromSearchView){
            return "";
        }
        var batchInfo = moduleData.batchInfo;
        if(!batchInfo){
            var firstBatch=moduleData.moduleBatches.length>0 ? moduleData.moduleBatches[0] : null;
            batchInfo=firstBatch;
        }
        var dateDetail=S.getLocaleText("exploreView.moduleDetailedPopup.dateToBeAnnounced");
        if(batchInfo && batchInfo.batchStartDate && batchInfo.batchEndDate){
            dateDetail =S.getLocaleText("skillDetailedView.listing.barchFromToDate").format(moment(batchInfo.batchStartDate).format(Skilltron.app.StaticDataHelper.getReportDateFormat()), moment(batchInfo.batchEndDate).format(Skilltron.app.StaticDataHelper.getReportDateFormat()));
        }
        return this.showModuleStatistic("corp-icon-due-18",dateDetail,"due-date",true);

    },
    renderDueDateForLive:function(moduleData){
        var dueDateStatistic = "";
        var isLiveModuleAndConcluded = moduleData.isLiveModule() && !moduleData.isDraft();
        if(isLiveModuleAndConcluded)
        {
            dueDateStatistic = S.getLocaleText("skillDetailedView.listing.recordingAvailable")
        } else {
            if (moduleData.metaInformation) {
                var metaInfo = JSON.parse(moduleData.metaInformation);
                var scheduledDate = metaInfo.scheduledDate;
                var scheduledText = S.getLocaleText("skillDetailedView.listing.scheduledOn");
                if (moduleData.isComplete) {
                    scheduledDate = moduleData.liveSessionEndTime;
                    scheduledText = S.getLocaleText("skillDetailedView.listing.completedOn");
                }
                if (this.props.isLiveNow) {
                    scheduledText = S.getLocaleText("skillDetailedView.listing.sessionStartedOn");
                    scheduledDate = moduleData.publishDate;
                }
                if (scheduledDate) {
                    dueDateStatistic = "{0} {1} {2}".format(scheduledText, moment(scheduledDate).format(Skilltron.app.StaticDataHelper.getReportDateFormat()), Skilltron.app.AppHelper.getTimeZoneString());
                } else {
                    dueDateStatistic = S.getLocaleText("skillDetailedView.listing.liveModuleScheduleMessage");
                }

            } else {
                dueDateStatistic = S.getLocaleText("skillDetailedView.listing.liveModuleScheduleMessage");
            }
        }
        return this.showModuleStatistic("corp-icon-due-18",dueDateStatistic,"due-date",true);

    },

    showModuleStatistic: function (iconCls, content,ctrCls,newIcon) {
        ctrCls=ctrCls ? ctrCls : "";
        newIcon=Boolean(newIcon);
        if (content) {
            return (
                <div className={"activity-data-sub eq-height-div {0}".format(ctrCls)}>
                    <AppIcon ctrCls="activity-icon" iconCls={iconCls} isNewIcon={newIcon}/>
                    <div className="item-content">{content}</div>
                </div>
            );
        } else {
            return null;
        }

    },

});
