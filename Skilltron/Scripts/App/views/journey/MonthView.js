Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.MonthView = React.createClass({
    mixins: [SortableMixin],

    sortableOptions: {
        handle: ".element-thumbnail",
        disabled: false,
        ghostClass: 'reorder-ghost',
        model: "elementCollection",
        fallbackTolerance: 0,
        ref: "month-collection",
        group: {name: "sample"},
        forceFallback: Heuristix.BrowserDetect.isFirefox()

    },

    propTypes: {
        elementCollection: React.PropTypes.array,
        monthValue: React.PropTypes.object,
        findJourneyModuleById: React.PropTypes.func,
        updateElementLocally: React.PropTypes.func,
        isDragDisabled: React.PropTypes.bool,
        isDropAllowed: React.PropTypes.bool,
        onDragEnd: React.PropTypes.func,
        onDragStart: React.PropTypes.func,
        isInApprovalMode: React.PropTypes.bool,
        canDelete: React.PropTypes.bool,
        isJourneyApproved: React.PropTypes.bool,
        displayMultipleBatchPopup: React.PropTypes.bool,
        isJourneySubmittedForApproval: React.PropTypes.bool,
        journeyData: React.PropTypes.object,
        isMasterView: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            elementCollection: [],
            monthValue: moment().set('date', 1),
            findJourneyModuleById: Utils.emptyFn,
            updateElementLocally: Utils.emptyFn,
            isDragDisabled: false,
            isDropAllowed: true,
            onDragEnd: Utils.emptyFn,
            onDragStart: Utils.emptyFn,
            isInApprovalMode: false,
            canDelete: false,
            isJourneyApproved: false,
            displayMultipleBatchPopup: false,
            isJourneySubmittedForApproval: false,
            isMasterView: false
        };
    },

    getInitialState: function () {
        return {
            displayRemoveConfirmation: false,
            selectedModule: null,
            displayMultiBatchPopup: false,
            selectedBatchId: 0,
            dateLessModuleMonthValue: null
        };
    },

    componentDidMount: function () {
        this.sortableOptions.disabled = !this.props.isDropAllowed;
    },

    handleStart: function (e) {
        var initialPosition = e.oldIndex + 1;
        var moduleId = parseInt(e.item.getAttribute("data-module"));

        var moduleData = this.props.elementCollection.find(function (item) {
            return (item.moduleId === moduleId);
        });
        var allowedMonths = [];
        moduleData.scheduleDateCollection.forEach(function (scheduledData) {
            allowedMonths.push(moment(scheduledData.scheduledDate));
        })
        if (!moduleData.isDatelessBatchPresent()) {
            this.props.onDragStart(allowedMonths);
        }
    },

    handleEnd: function (event) {
        var moduleId = parseInt(event.item.getAttribute("data-module"));
        var moduleData = this.props.findJourneyModuleById(moduleId);
        if (!(this.props.isDropAllowed && this.canPerformEditOperation())) {
            console.log("drop not allowed");
        } else {
            this.updateCollectionOrder(event.newIndex, moduleData);
            this.setState({
                selectedModule: moduleData
            }, function () {
                this.props.updateElementLocally();
            });
        }
    },

    handleAdd: function (e) {
        var moduleId = parseInt(e.item.getAttribute("data-module"));
        var moduleData = this.props.findJourneyModuleById(moduleId);
        this.updateCollectionOrder(e.newIndex, moduleData);
        if (this.props.displayMultipleBatchPopup) {
            if (moduleData.metaData && moduleData.metaData.batchId) {
                this.setState({
                    selectedModule: moduleData,
                    displayMultiBatchPopup: true,
                    selectedBatchId: moduleData.metaData.batchId
                });
            } else {
                this.setState({selectedModule: moduleData, displayMultiBatchPopup: true});
            }
        }
        if (moduleData.isDatelessBatchPresent()) {
            if (moduleData.scheduleDateCollection.length === 1) {
                moduleData.setSelectedBatchId(moduleData.scheduleDateCollection[0].batchId);
                moduleData.setTargetMonth(this.props.monthValue);
                this.props.updateElementLocally();
            } else {
                // display batch selection popup
                this.setState({displayMultiBatchPopup: true, selectedModule: moduleData});
            }
        }

        if (!(this.props.isDropAllowed && this.canPerformEditOperation())) {
            console.log("drop not allowed");
        } else {
            if (moduleData) {
                if (!this.props.isMasterView && moduleData.isLearnerAssignedToModule()) {

                } else {
                    if (this.props.journeyData.isModuleTargetMonthInsideJourney(this.props.monthValue)) {
                        moduleData.setTargetMonth(this.props.monthValue);
                    }
                    if (moduleData.scheduleDateCollection.length > 0) {
                        if (moduleData.scheduleDateCollection.length === 1 && moduleData.isClassRoomModule()) {
                            var toSelectBatchId = moduleData.scheduleDateCollection[0].batchId;
                            moduleData.setSelectedBatchId(toSelectBatchId);
                        } else if (moduleData.isClassRoomModule() && moduleData.scheduleDateCollection.length > 1) {
                            var batchesForCurrentMonth = moduleData.getBatchesForMonth(this.props.monthValue);
                            if (batchesForCurrentMonth.length === 1) {
                                moduleData.setSelectedBatchId(batchesForCurrentMonth[0].batchId);
                            } else {
                                moduleData.removeMonthInfo();
                                this.setState({selectedModule: moduleData, displayMultiBatchPopup: true});
                            }
                        }
                    }
                    this.props.updateElementLocally();
                }
            }
        }
        // this.props.onDragEnd(null);
        e.stopPropagation();
    },

    updateCollectionOrder: function (index, module) {
        var elementCollection = this.props.elementCollection;
        var existingIndex = elementCollection.findIndex(function (element) {
            return element.moduleId === module.moduleId;
        });
        if (existingIndex !== -1) {
            elementCollection.splice(existingIndex, 1);
        }
        elementCollection.splice(index, 0, module);
        elementCollection.forEach(function (element, position) {
            element.setModuleOrder(position);
        });
    },

    render: function () {
        // <AppIcon iconCls="icon-next" ctrCls="month-next"/>
        return (
            <li className="month-container col-md-4 col-lg-4">
                <div className="month-title">
                    <div className="month-label">
                        {this.props.monthValue.format("MMMM YYYY")}
                    </div>
                </div>
                {this.displayJourneyThumbnails()}
                {this.displayConfirmationMessage()}
                {this.displayMultiBatchPopup()}
            </li>
        );
    },

    displayJourneyThumbnails: function () {
        // <AppIcon ctrCls="skill-icon" iconCls="icon-skill-loading"/>
        var me = this, canPerformEditOperation = this.canPerformEditOperation();
        var elementCollection = this.props.elementCollection.map(function (moduleData, i) {
            var removeButton = "";
            if (canPerformEditOperation) {
                removeButton = (
                    <AppButton
                        buttonCls="remove-element month-preview"
                        buttonData={moduleData}
                        buttonLabel="Remove"
                        clickHandler={this.displayConfirmation}/>
                );
            }
            var scheduledDate = "";
            if (moduleData.isClassRoomModule()) {
                var selectedBatchId = moduleData.metaData.batchId;
                var selectedBatch = moduleData.scheduleDateCollection.find(function (batchItem) {
                    return (batchItem.batchId === selectedBatchId);
                });
                if (selectedBatch && selectedBatch.scheduledDate) {
                    scheduledDate = "{0} - {1}".format(selectedBatch.scheduledDate.format("D"), selectedBatch.scheduledEndDate.format("D MMM, YYYY"));
                }
            } else if (moduleData.isLiveModule()) {
                var selectedBatch = moduleData.scheduleDateCollection[0];
                if (selectedBatch) {
                    scheduledDate = selectedBatch.scheduledDate.format("D MMM, YYYY");
                }
            }
            return (
                <li className="element-thumbnail" key={moduleData.moduleId} data-module={moduleData.moduleId}
                    onClick={function () {
                        if (me.props.isInApprovalMode) {
                            // display popup
                            moduleData.metaInformation = "{}";
                            Skilltron.app.AppHelper.showUserAlert({
                                messageText: (
                                    <SkilltronUI.util.LocalizedOverlay ctrCls="module-detail-overlay journey-mode">
                                        <SkilltronUI.view.exploration.ModuleExplorationDetailedView
                                            moduleData={moduleData}
                                            user={me.props.user}
                                        />
                                    </SkilltronUI.util.LocalizedOverlay>
                                )
                            });


                        } else if (me.props.isJourneyApproved) {
                            me.goToModulePage(moduleData);
                        }
                    }}>
                    <div className="module-name-container">
                        <div className="module-name month-preview" title={moduleData.name}>{moduleData.name}</div>
                    </div>
                    <div className="skill-name">{moduleData.skillName}</div>
                    <div className="module-type-name">{moduleData.getModuleTypeName()}</div>
                    {/*<AppIcon iconCls={moduleData.getModuleTypeIcon()} ctrCls="module-type-icon"/>*/}
                    <div className="module-scehduled-date">{scheduledDate}</div>
                    {removeButton}
                </li>
            );
        }, this);


        var dropHereMessage = "";
        if (this.props.isDropAllowed) {
            dropHereMessage = (
                <li className="element-thumbnail empty-month">
                    <div
                        className="empty-label uppercase">{"DRAG {0} HERE".format(S.getLocaleText("common.modules"))}</div>
                </li>
            );
        } else {
            dropHereMessage = (
                <li className="element-thumbnail empty-month solid-border">
                </li>
            );
        }

        if (!canPerformEditOperation) {
            dropHereMessage = "";
        }

        return (
            <ul className="journey-element-collection" ref="month-collection">
                {elementCollection}
                {dropHereMessage}
            </ul>
        );
    },

    canPerformEditOperation: function () {
        if (this.props.isInApprovalMode) {
            // manager view
            return (this.props.isJourneySubmittedForApproval);
        } else {
            // learner view
            return !(this.props.isJourneySubmittedForApproval || this.props.isJourneyApproved);
        }
    },

    displayConfirmation: function (e, moduleData) {
        e.stopPropagation();
        if (!moduleData.isLearnerAssignedToModule()) {
            this.setState({displayRemoveConfirmation: true, selectedModule: moduleData});
        }
    },

    removeConfirmation: function () {
        this.setState({displayRemoveConfirmation: false, selectedModule: null});
    },

    displayConfirmationMessage: function () {
        var toRender = "";
        if (this.state.displayRemoveConfirmation) {
            toRender = (
                <SkilltronUI.util.LocalizedOverlay ctrCls="remove-module-confirmation">
                    <div>
                        <div className="heading-text">{
                            "This {0} will move back to the {1} list, if you would like to remove this from the journey, please delete it from the {1} list".format(S.getLocaleText("common.module"), S.getLocaleText("common.module"), S.getLocaleText("common.module"))
                        }</div>
                        <AppButton buttonLabel="Cancel"
                                   buttonCls="action"
                                   buttonIconCls="icon-okay"
                                   clickHandler={this.removeConfirmation}/>
                        <AppButton buttonLabel="Remove"
                                   buttonCls="secondary-button"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={this.removeModuleTargetMonth}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    removeModuleTargetMonth: function () {
        this.state.selectedModule.removeMonthInfo();
        this.removeConfirmation();
        this.props.updateElementLocally();
    },

    goToModulePage: function (moduleItem) {
        if (!moduleItem.isLiveModule()) {
            Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(moduleItem.moduleId));
        }
    },

    displayMultiBatchPopup: function () {
        var toReturn = "";
        if (this.state.displayMultiBatchPopup) {
            var batchesForCurrentMonth = [];
            if (this.state.selectedModule.isDatelessBatchPresent()) {
                // displaying all batches
                batchesForCurrentMonth = this.state.selectedModule.scheduleDateCollection;
            } else {
                batchesForCurrentMonth = this.state.selectedModule.getBatchesForMonth(this.props.monthValue);
            }
            var batchSelectOption = batchesForCurrentMonth.map(function (batchItem) {
                var batchMetaData = JSON.parse(batchItem.batchMetaData);
                return (
                    <div key={batchItem.batchId} className="batch-row">
                        <SkilltronUI.util.Checkbox
                            cls={""}
                            checked={this.isBatchSelected(batchItem.batchId)}
                            data={batchItem}
                            onCheckboxChange={this.selectBatch}/>
                        {"{0}".format(batchItem.scheduledDate ? batchItem.scheduledDate.format("Do MMMM h:mm A") : "This {0} has no batches yet".format(S.getLocaleText("common.module")))}
                    </div>
                );
            }, this);

            toReturn = (
                <SkilltronUI.util.LocalizedOverlay ctrCls="multi-batch-overlay">
                    <div className="module-batches-container">
                        <div
                            className="heading-text">{"This {0} has {1} {2} in {3} Please Select one".format(S.getLocaleText("common.module"), batchesForCurrentMonth.length, S.getLocaleText("common.batches"), this.props.monthValue.format("MMMM"))}</div>
                        <div className="module-heading-container">
                            <AppIcon iconCls={this.state.selectedModule.getModuleTypeIcon()} ctrCls="module-type-icon"/>
                            <div className="module-name" title={this.state.selectedModule.name}>
                                {this.state.selectedModule.name}
                            </div>
                        </div>
                        {batchSelectOption}
                        <AppButton buttonLabel="Select"
                                   buttonCls="text-uppercase action"
                                   buttonIconCls="icon-okay"
                                   disabled={(this.state.selectedBatchId === 0)}
                                   clickHandler={this.selectBatchForModule}/>
                        <AppButton buttonCls="close-popup secondary-button"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={this.removeMultiBatchPopup}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toReturn;
    },

    removeMultiBatchPopup: function () {
        if (this.state.selectedBatchId === 0) {
            this.state.selectedModule.removeMonthInfo();
        }
        this.setState({
            displayMultiBatchPopup: false,
            selectedModule: null,
            selectedBatchId: 0
        }, this.props.updateElementLocally);
    },

    selectBatch: function (isChecked, e, batchItem) {
        var toSetBatchId = 0;
        if (!isChecked) {
            toSetBatchId = batchItem.batchId;
        }
        this.setState({selectedBatchId: toSetBatchId, dateLessModuleMonthValue: batchItem.scheduledDate});
    },

    isBatchSelected: function (toCheckBatchId) {
        return (this.state.selectedBatchId === toCheckBatchId);
    },

    selectBatchForModule: function () {
        this.state.selectedModule.setSelectedBatchId(this.state.selectedBatchId);
        if (this.state.selectedModule.isDatelessBatchPresent()) {
            var toSetMonth = this.state.dateLessModuleMonthValue ? this.state.dateLessModuleMonthValue : this.props.monthValue;
            if (this.props.journeyData.isModuleTargetMonthInsideJourney(toSetMonth)) {
                this.state.selectedModule.setTargetMonth(toSetMonth);
            } else {
                this.state.selectedModule.removeMonthInfo();
            }
            this.props.updateElementLocally();
        } else {
            if (this.props.journeyData.isModuleTargetMonthInsideJourney(this.props.monthValue)) {
                this.state.selectedModule.setTargetMonth(this.props.monthValue);
            } else {
                this.state.selectedModule.removeMonthInfo();
            }
            this.props.updateElementLocally();

        }
        this.setState({displayMultiBatchPopup: false, selectedModule: null, selectedBatchId: 0});
    }

});
