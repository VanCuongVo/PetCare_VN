using PetCareVN_BE.Domain.Common;

namespace PetCareVN_BE.Domain.Entities;

public class SystemMeta : BaseEntity
{
    public string Key { get; set; } = string.Empty;
    public string Value { get; set; } = string.Empty;
}
