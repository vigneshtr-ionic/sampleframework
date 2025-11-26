Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.exploration");

SkilltronUI.view.exploration.TargetGroupListingView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        user: React.PropTypes.object,
        moduleData: React.PropTypes.object
    },

    componentDidMount: function () {
        this.getDiscoverabilityMasterData();
    },

    showEmptyData: function () {
        return <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 module-detail-empty-view"
                                               iconCls="icon-module2"
                                               displayMsg={S.getLocaleText("moduleExploration.detailedView.noTargetLearnersMsg")}/>;
    },

    showFetchingMessage: function () {
        return <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 module-detail-empty-view"
                                               iconCls="icon-module2"
                                               displayMsg={S.getLocaleText("moduleExploration.detailedView.fetchingTargetLearnersMsg")}/>;
    },

    showData: function () {
        if (Object.keys(this.props.moduleData).length === 0 && this.props.moduleData.constructor === Object) {
            return <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 module-detail-empty-view"
                                                   iconCls="icon-module2"
                                                   displayMsg={S.getLocaleText("moduleExploration.detailedView.noTargetLearnersMsg")}/>;
        }
        return (<div className={"col-xs-12 discoverability-targets no-padding"}>
            {this.renderUdfTags()}
            {this.renderTagsAndCompetency()}
        </div>);
    },

    renderUdfTags: function () {
        var udfFields = this.state.userDefinedFields, discoverabilityData = this.props.moduleData.discoverabilityData,
            udfTargets = [], udfTags = "";
        if (udfFields.length > 0) {
            udfFields.forEach(function (field, index) {
                var udfTags = [];
                var selectedValues = discoverabilityData["metaField_{0}".format(field.fieldId)];
                if (selectedValues?.length > 0) {
                    selectedValues.forEach(function (selectedValue) {
                        udfTags.push(<SkilltronUI.util.AppTag key={selectedValue.listItemId}
                                                              title={selectedValue.listItemValue}
                                                              ctrCls={"skill-name "}/>);
                    });
                } else {
                    udfTags.push(<SkilltronUI.util.AppTag key={field.fieldId}
                                                          title={"All"}
                                                          ctrCls={"skill-name "}/>);
                }
                udfTargets.push(
                    <div key={field.fieldId} className={"udf-target"}>
                        <div className={"input-label-item"}>
                            {field.fieldName}
                        </div>
                        {udfTags}
                    </div>);
            }, this);
            udfTags = <div className={"col-xs-6 udfs-tags"}>
                <div className={"learner-section-heading  heading-text"}>
                    {S.getLocaleText("moduleExploration.detailedView.targetedAtLabel")}
                </div>
                {udfTargets}
            </div>
        }
        return udfTags;
    },

    renderTagsAndCompetency: function () {
        return (<div className={"col-xs-6"}>
            {this.renderTags()}
            {this.renderCompetencyLevelTag()}
        </div>);
    },

    renderTags: function () {
        var tags = "";
        if (this.props.moduleData.discoverabilityData.moduleTags.length > 0) {
            var primaryTags = this.props.moduleData.discoverabilityData.getPrimaryTags().map(function (tag) {
                return <SkilltronUI.util.AppTag key={tag.tagId} title={tag.tagName} ctrCls="skill-name"/>;
            });
            var secondaryTags = this.props.moduleData.discoverabilityData.getSecondaryTags().map(function (tag) {
                return <SkilltronUI.util.AppTag key={tag.tagId} title={tag.tagName} ctrCls="skill-name"/>;
            });

            tags = (
                <div className={"col-xs-12 tags-targets"}>
                    {primaryTags.length === 0 ? "" :
                        <div className={"learner-section-heading  heading-text"}>
                            {S.getLocaleText("skillDetailedView.creation.moduleTag1")}
                        </div>
                    }
                    {primaryTags.length === 0 ? "" :
                        <div className={"tags"}>
                            {primaryTags}
                        </div>
                    }
                    {secondaryTags.length === 0 ? "" :
                        <div className={"learner-section-heading  heading-text"}>
                            {S.getLocaleText("skillDetailedView.creation.moduleTag2")}
                        </div>
                    }
                    {secondaryTags.length === 0 ? "" :
                        <div className={"tags"}>
                            {secondaryTags}
                        </div>
                    }
                </div>);
        }
        return tags;
    },

    renderCompetencyLevelTag: function () {
        var competencyMap = "";
        if (this.props.moduleData.discoverabilityData.competencyLevel !== 0) {
            var mappedCompetency = this.state.competencyLevels.find(function (competencyLevel) {
                return competencyLevel.level === this.props.moduleData.discoverabilityData.competencyLevel;
            }, this);
            competencyMap = (<div className={"col-xs-12 tags-targets"}>
                <div className={"learner-section-heading  heading-text"}>
                    {S.getLocaleText("moduleExploration.detailedView.competencyLevelLabel")}
                </div>
                <div className={"tags"}>
                    <SkilltronUI.util.AppTag key={mappedCompetency.level}
                                             title={mappedCompetency.levelName}
                                             ctrCls={"skill-name "}/>
                </div>
            </div>)
        }
        return competencyMap;
    },

    getDiscoverabilityMasterData: function () {
        var me = this;
        var getTagsAndCompetencyLevels = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getUserDefinedFieldsAndCompetencyLevels/{0}".format(this.props.moduleData.skillId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                data = JSON.parse(data);

                me.setState({
                    competencyLevels: data.competencyLevels,
                    moduleTags: data.moduleTags
                }, function () {
                    me.getOrganizationMetaFields();
                });
            }
        });
        getTagsAndCompetencyLevels.submitRequest();
    },

    getOrganizationMetaFields: function () {
        var me = this;
        var getUserDefinedFieldsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getOrganizationMetaFields"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                data = JSON.parse(data);
                var listUdfs = [];
                data.forEach(function (field) {
                    var udf = new Skilltron.model.UserDefinedField(field);
                    if (udf.isListType()) {
                        listUdfs.push(udf);
                    }
                });

                if (me.props.user.dbPointer.toLowerCase() === "mnm" || me.props.user.dbPointer.toLowerCase() === "mnmqa") {
                    listUdfs = me.reOrderUdfFields(listUdfs);
                }

                listUdfs.forEach(function (metaDataField) {
                    me.props.moduleData.discoverabilityData["metaField_{0}".format(metaDataField.fieldId)] = [];
                    if (me.props.moduleData.discoverabilityData.udfValues) {
                        me.props.moduleData.discoverabilityData.udfValues.forEach(function (udfValue) {
                            if (udfValue.fieldId === metaDataField.fieldId) {
                                var labelItem = metaDataField.allowedValues.find(function (allowedValue) {
                                    return allowedValue.listItemId === udfValue.listItemId;
                                });
                                udfValue.value = udfValue.listItemId, udfValue.listItemValue = (labelItem) ? labelItem.listItemValue : "All";
                                if (me.props.moduleData.discoverabilityData["metaField_{0}".format(metaDataField.fieldId)]) {
                                    me.props.moduleData.discoverabilityData["metaField_{0}".format(metaDataField.fieldId)].push(udfValue);
                                } else {
                                    me.props.moduleData.discoverabilityData["metaField_{0}".format(metaDataField.fieldId)] = [udfValue];
                                }
                            }
                        });
                    }
                });
                me.setState({
                    userDefinedFields: listUdfs,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                });
            }
        });
        getUserDefinedFieldsOperation.submitRequest();
    },

    reOrderUdfFields: function (udfList) {
        var orderedUdfList = [];
        var mnmOrder = [7, 10, 9, 12, 2, 6, 3];
        mnmOrder.forEach(function (orderId) {
            udfList.forEach(function (udf) {
                if (udf.fieldId === orderId) {
                    orderedUdfList.push(udf);
                }
            });
        });
        return orderedUdfList;
    },
});
