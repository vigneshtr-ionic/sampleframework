import moment from 'moment';
export const formatToHumanizedText  = (minutes, S) => {
  const duration = moment.duration(minutes, 'minutes');
  const totalSeconds = duration.asSeconds();

  const mins = Math.floor(totalSeconds / 60);
  const secs = Math.round(totalSeconds % 60);
  if(mins === 0 & secs === 0 ){
    return '-';
  }
  if (mins === 0) {
    return `${secs} ${secs !== 1 ? S.getLocaleText("common.secs") : S.getLocaleText("common.sec")}`;
  }
  if (secs === 0) {
    return `${mins} ${mins !== 1 ? S.getLocaleText("common.mins") : S.getLocaleText("common.min")}`;
  }
  return `${mins} ${mins !== 1 ? S.getLocaleText("common.mins") : S.getLocaleText("common.min")} ${secs} ${secs !== 1 ? S.getLocaleText("common.seconds") : S.getLocaleText("common.second")}`;
};
