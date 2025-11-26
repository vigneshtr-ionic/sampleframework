Utils.namespace("Skilltron.activity.model");

Skilltron.activity.model.InteractiveAnalyticsModel = (function () {
    var InteractiveAnalyticsModelClass = function (config) {
        config = config || {};

        this.parsedAnalyticsResponse = config;

        switch (config.viewState) {
            case 1:
                this.columnData = this.getScormDetailsByUserColumns(config);
                break;
            case 2:
                this.columnData = this.getScormDetailsByQuestionsColumns();
                break;
            case 3:
                this.columnData = this.getScormDetailsByQuestionDrilldown(config);
                break;
            default:
                this.columnData = null;
                break;
        }

    };

    Utils.extend(InteractiveAnalyticsModelClass.prototype, {
        getScormDetailsByQuestionDrilldown: function (config) {
          var tableColumns = [
            {
              key: "question",
              name: S.getLocaleText("interactiveActivityView.analyticsView.questionLabel"),
              cls: "col-xs-3",
              spanningColumn: true,
              dependentSpanningColumn: "userDetail"
            },
            {
              key: "date",
              name: S.getLocaleText("interactiveActivityView.analyticsView.dateLabel"),
              cls: "col-xs-2",
              spanningColumn: true,
              dependentSpanningColumn: "userDetail"
            },
            {
              key: "userFullName",
              name: S.getLocaleText("common.userFullName"),
              cls: "col-xs-2",
              renderer: function (data) {
                return Skilltron.app.AppHelper.toTitleCase(data.userFullName)
              }
            },
            {
              key: "userName",
              name: S.getLocaleText("common.userName"),
              cls: "col-xs-2 text-ellipsis"
            },
            {
              key: "attempts",
              name: S.getLocaleText("interactiveActivityView.analyticsView.attemptsLabel"),
              cls: "col-xs-2"
            },
            {
              key: "result",
              name: S.getLocaleText("interactiveActivityView.analyticsView.quizResultsLabel"),
              cls: "col-xs-2",
              renderer: function(data) {
                  var iconCls = data.result === "Correct" ? "icon-correct" : "icon-wrong";
                  return data.result === "N/A" ? "N/A" : <AppIcon ctrCls={iconCls} iconCls={iconCls} />;
              }
            }
          ]

          return tableColumns;
        },

        getScormDetailsByUserColumns: function (config) {
          var tableColumns = [
            {
              key: "userDisplayName",
              name: S.getLocaleText("common.userFullName"),
              cls: "col-xs-3 half-string-column",
              sortable: true,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.STRING
            },
            {
              key: "userName",
              name: S.getLocaleText("common.userName"),
              cls: "col-xs-6 text-ellipsis username-field half-string-column",
              sortable: true,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.STRING
            },
            {
              key: "userStatus",
              name: S.getLocaleText("common.userStatus"),
              cls: "text-ellipsis username-field half-string-column",
              sortable: true,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.NUMBER,
              renderer: function (data) {
                  return Skilltron.model.User.getUserStatus(data.userStatus);
              }
            },
            {
              key: "startDate",
              name: S.getLocaleText("interactiveActivityView.analyticsView.startDateLabel"),
              cls: "col-xs-3 half-string-column",
              sortable: false,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.DATE
            },
            {
              key: "endDate",
              name: S.getLocaleText("interactiveActivityView.analyticsView.endDateLabel"),
              cls: "col-xs-3 half-string-column",
              sortable: false,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.DATE
            },
            {
              key: "isCompleted",
              name: S.getLocaleText("interactiveActivityView.analyticsView.isCompletedLabel"),
              cls: "col-xs-3 half-string-column",
              sortable: false,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.STRING
            },
            {
              key: "quizResult",
              name: S.getLocaleText("interactiveActivityView.analyticsView.quizResultsLabel"),
              cls: "col-xs-3 one-third-string-column",
              sortable: false,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.STRING
            },
            {
              key: "score",
              name: S.getLocaleText("interactiveActivityView.analyticsView.scoreLabel"),
              cls: "col-xs-3 one-third-string-column",
              sortable: false,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.STRING
            }
          ]
          return tableColumns;
        },

        mergeAnalyticsInfoWithUdf: function(config , tableColumns){
          var udfColumn = config.viewState === 3
              ? config.analyticsInfo[0].userDetail[0].userDefinedFields
              : config.analyticsInfo[0].userDefinedFields;
          udfColumn.forEach(function(field){
              tableColumns.push({
                key: field.fieldName.toLowerCase().split(' ').join('_'),
                name: field.fieldName,
                cls: "col-xs-2 text-ellipsis half-string-column",
                sortable: true,
                toolTip: function(data){
                  return data[field.fieldName.toLowerCase().split(' ').join('_')];
                },
                /*searchable: field.fieldType === "List" ? false : true,*/
                searchable: false, // To be changed once search implemented
                filterable: field.fieldType === "List" ? true : false,
                fieldData: field,
                type: Skilltron.model.ColumnType.STRING
              })
          });

          return tableColumns
        },

        getScormDetailsByQuestionsColumns: function (config) {
          var tableColumns = [
            {
              key: "question",
              name: S.getLocaleText("interactiveActivityView.analyticsView.questionLabel"),
              cls: "col-xs-6",
              sortable: true,
              searchable: true,
              filterable: false,
              type: Skilltron.model.ColumnType.STRING
            },
            {
              key: "numberOfUsersAnswered",
              name: S.getLocaleText("interactiveActivityView.analyticsView.numberOfUsersAnsweredLabel"),
              cls: "col-xs-2 large-number-column",
              sortable: false,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.NUMBER
            },
            {
              key: "numberAnsweredFirst",
              name: S.getLocaleText("interactiveActivityView.analyticsView.numberAnsweredFirstLabel"),
              cls: "col-xs-2 large-number-column",
              sortable: false,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.NUMBER
            },
            {
              key: "numberAnsweredInSecondOrMore",
              name: S.getLocaleText("interactiveActivityView.analyticsView.numberAnsweredInSecondOrMoreLabel"),
              cls: "col-xs-2 large-number-column",
              sortable: false,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.NUMBER
            }
          ];

          return tableColumns;
        }

    });
    return InteractiveAnalyticsModelClass;
})();

module.exports = Skilltron.activity.model.InteractiveAnalyticsModel;
