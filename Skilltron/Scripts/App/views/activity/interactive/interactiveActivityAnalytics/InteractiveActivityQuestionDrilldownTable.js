Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.interactive");

SkilltronUI.view.interactive.InteractiveActivityQuestionDrilldownTable = React.createClass({

    propTypes: {
        columnData: React.PropTypes.array.isRequired,
        rowData: React.PropTypes.array.isRequired
    },

    getInitialState: function () {
        return {
        }
    },

    componentDidMount: function () {
    },

    render: function() {
      return (<div className={"interactive-analytics-Questions-Drilldown-table-ctr"}>
                    <div className="header-row-ctr">
                      {this.fetchHeaderRowElements()}
                    </div>
                    <div className="table-rows-ctr">
                      {this.fetchTableRowElements()}
                    </div>
              </div>);
    },

    fetchHeaderRowElements: function(){
        var headerRow = this.props.columnData.map(function(columnData){
          return(
            <div className={"header-cell {0}".format(columnData.cls)}>
              {columnData.name}
            </div>
          )
        });
        return headerRow;
    },

    fetchTableRowElements: function(){
        var tableRows = this.props.columnData.map(function(columnData){
          var colData = this.props.rowData.map(function(rowData , index){
            if(columnData.renderer){
              if(columnData.spanningColumn){
                var rows = (<div key={"row-index-{0}-{1}".format(index , columnData.key)} className="table-cell spanning-cell" style={{ height: '{0}px'.format(40*rowData[columnData.dependentSpanningColumn].length )}} >
                              <div className="spanning-cell-value">
                                {columnData.renderer(rowData)}
                              </div>
                            </div>);
              }else{
                var rows = rowData.userDetail.map(function(userData , i){
                  return (<div key={"row-index-{0}-{1}-{2}".format(index , columnData.key , i)} className="table-cell">{columnData.renderer(userData)}</div>)
                });
              }
            }else{
              if(columnData.spanningColumn){
                var rows = (<div key={"row-index-{0}-{1}".format(index , columnData.key)} className="table-cell spanning-cell" style={{ height: '{0}px'.format(40*rowData[columnData.dependentSpanningColumn].length )}} >
                  <div className="spanning-cell-value">
                      {rowData[columnData.key]}
                  </div>
                </div>);
              }else{
                var rows = rowData.userDetail.map(function(userData , i){
                  return (<div key={"row-index-{0}-{1}-{2}".format(index , columnData.key , i)} className="table-cell">{userData[columnData.key]}</div>)
                });
              }
            }
            return rows;
          });
          return <div key={"row-{0}".format(columnData.key)} className={"table-col-ctr {0}".format(columnData.cls)}>{colData}</div>
        }, this);
        return tableRows;
    }

});
