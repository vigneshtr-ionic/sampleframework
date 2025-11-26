Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.LearningSummary = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        ctrCls: React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            ctrCls: ""
        };
    },

    getInitialState: function () {
        return {
            selectedBreakdownFieldId: -1
        };
    },
    componentDidMount: function () {
        this.fetchDataForNewBreakdown();
    },
    showEmptyData: function () {
        // react expects a false value to be returned.
        return false;
    },
    showData: function () {
        var fieldName = "", dropdownItems = [], defaultSelection = 0, me = this;

        this.state.breakdownFields.forEach(function (item, index) {
            if (this.state.selectedBreakdownFieldId === item.fieldId) {
                defaultSelection = index;
                fieldName = item.fieldName;
            }
            dropdownItems.push({
                value: item.fieldId,
                label: S.getLocaleText("admin.dashboardView.learningSummary.dropdownItem").format(item.fieldName)
            });
        }, this);

        var renderFunction = function (data, key) {
            var valueToDisplay = data[this.key];
            if (key === "fieldName") {
                var currentField = me.state.breakdownFields.find(function (field) {
                    return field.fieldId === this.state.selectedBreakdownFieldId;
                }, me);

                if (currentField && currentField.isListType()) {
                    var valueObject = currentField.getAllowedValueObject(valueToDisplay);
                    valueToDisplay = valueObject ?  valueObject.listItemValue : "";
                }
            }
            return (
                <div>
                    <div className="hidden-sm hidden-md hidden-lg">
                        {(this.name === fieldName) ? "{0}".format(valueToDisplay) : "{0} : {1}".format(this.name, valueToDisplay)}
                    </div>
                    <div className="hidden-xs">
                        {"{0}".format(valueToDisplay)}
                    </div>
                </div>
            );
        };

        var columns = [
            {
                key: "fieldName",
                name: fieldName,
                cls: "col-sm-4 col-xs-12 break-long-text learner-type half-string-column",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: renderFunction
            },
            {
                key: "learnersCount",
                name: S.getLocaleText("common.learners"),
                cls: "col-sm-2 col-xs-6 text-center",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: renderFunction
            },
            {
                key: "modulesCount",
                name: S.getLocaleText("common.modules"),
                cls: "col-sm-2 col-xs-6 text-center",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: renderFunction
            },
            {
                key: "completionPercentage",
                name: S.getLocaleText("admin.dashboardView.learningSummary.completePercentageColumnHeading"),
                cls: "col-sm-4 col-xs-12 break-long-text progressbar-container half-string-column",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return (
                        <div className="progressbar-item">
                            <div id={"progressbar_{0}".format(data.identifier)} className="progress-bar"
                                 data-value={data.completionPercentage}/>
                            <div className="progressbar-text">{"{0}%".format(data.completionPercentage)} </div>
                        </div>);
                }
            }
        ];

        var itemsContainer;
        if (this.state.items.length > 0) {
            itemsContainer = (<SkilltronUI.util.SearchWidget key={new Date().valueOf()}
                                                             nonSelectable={true}
                                                             title=""
                                                             rowsData={this.state.items}
                                                             columns={columns}
                                                             identifierColumn="identifier"
                                                             ctrCls="completion-rates-list"
                                                             editable={false}
                                                             deletable={false}
                                                             searchable={false}
                                                             hideBottomButtons={true}>
                <div className="text-center buttons-ctr"/>
            </SkilltronUI.util.SearchWidget>);
        } else {
            itemsContainer = (<div className="no-items-message">
                {S.getLocaleText("common.noItemsDisplay")}
            </div>);
        }
        var selectedBreakdownFieldId = this.state.selectedBreakdownFieldId,
            selectedBreakdown = dropdownItems.find(function(breakdown){
                return breakdown.value === selectedBreakdownFieldId;
            });
        return (
            <div className={"analytics-widget-container learning-summary " + this.props.ctrCls}>
               <SelectControl
                 value={selectedBreakdown}
                 options={dropdownItems}
                 onChange={this.changeBreakdownField}
               />
                {itemsContainer}
                <div className="bottom-separator"/>
            </div>);
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("admin.dashboardView.learningSummary.fetchingMessage"),
            containerCls = "analytics-widget-container fetching-message learning-summary " + this.props.ctrCls;
        return this.getCenteredMessageDisplay(containerCls, message, true);
    },

    changeBreakdownField: function (newvalue) {
        var fieldId = newvalue.value;
        if (this.state.selectedBreakdownFieldId !== fieldId) {
            this.setState({
                selectedBreakdownFieldId: fieldId
            }, function () {
                this.fetchDataForNewBreakdown();
            });
        }
    },

    displayCompletionRateAsProgress: function () {
        var elements = document.querySelectorAll('.progress-bar');
        for (var i = 0, len = elements.length; i < len; i++) {
            var element = elements[i];
            var progressBar = new ProgressBar.Line("#" + element.id, {
                color: "#33a356",
                strokeWidth: 10,
                trailColor: "#e2e8e9",
                trailWidth: 10,
                duration: 1500
            });
            var fraction = parseInt(element.getAttribute("data-value")) / 100;
            progressBar.animate(fraction, {
                duration: 250,
                step: function (state, line) {
                    line.setText("");
                }
            });
        }
    },

    fetchDataForNewBreakdown: function () {
        this.setState({
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        });

        var me = this;
        var getUserActiveData = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/getLearningSummaryDetailsForDashboard/{0}".format(me.state.selectedBreakdownFieldId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                if (data != null) {
                    var learningData = JSON.parse(data);
                    if (learningData.userDefinedFields.length > 0) {
                        var userDefinedFields = learningData.userDefinedFields.map(function (field) {
                            return new Skilltron.model.UserDefinedField(field);
                        });
                        userDefinedFields = userDefinedFields.filter(function (field) {
                            return field.isListType();
                        });

                        me.setState({
                            loadingState: userDefinedFields.length === 0 ?
                                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                            items: learningData.items,
                            breakdownFields: userDefinedFields,
                            selectedBreakdownFieldId: learningData.selectedBreakdownFieldId
                        }, function () {
                            if (userDefinedFields.length > 0) {
                                me.displayCompletionRateAsProgress();
                            }
                        });
                    } else {
                        me.setState({
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                        });
                    }
                } else {
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                    });
                }
            }
        });
        getUserActiveData.submitRequest();
    }

});
