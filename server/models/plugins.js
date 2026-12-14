// JSON output for every model: "id" instead of "_id", no "__v".
export function cleanJson(schema) {
  schema.set("toJSON", {
    virtuals: false,
    versionKey: false,
    transform(doc, ret) {
      if (ret._id !== undefined) {
        ret.id = String(ret._id);
        delete ret._id;
      }
      return ret;
    },
  });
}
