Utils.namespace("Skilltron.model.analytics");

Skilltron.model.analytics.InteractiveVideoAnalytics = (function () {
  var InteractiveVideoAnalyticsClass = function(data){
    this.groupbyData = data || [];
  };
  Utils.extend(InteractiveVideoAnalyticsClass.prototype, {
    getDataByRow: function(id){
      var row = this.groupbyData.filter(function(item){
        return item[0].id == id;
      });
      if(row.length > 0){
        return row[0];
      }else{
        return [];
      }
    }
  });
  return InteractiveVideoAnalyticsClass;
})();
module.exports = Skilltron.model.analytics.InteractiveVideoAnalytics;
